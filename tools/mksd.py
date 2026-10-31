#!/usr/bin/env python3
"""Assemble OpenDingux-HC SD cards for HiChip HC16xx handhelds.

Usage:
  mksd.py --target-dir <buildroot output/target> --rootfs <rootfs.ext4>
          --vendor <vendor dir> --out <dir> [device ...]

For each device it writes <out>/<device>/sdcard/ (copy these files onto a
FAT32 card), <device>.zip and <device>.img (MBR + FAT32 at 4 MiB).

The vendor bootloader in SPI flash loads cubegm/{vmlinux.uImage, dtb.bin,
avp.uImage, xgame-logo.bmp} (or the advapi32.dll / Bubbles.scr /
ApplicationFrame.dll names on 128 MB boards) from the card.  The kernel's
initramfs then runs cubegm/icube.sh, which starts OpenDingux-HC.  Vendor files
come from vendor/<device>/ (see extract_vendor.py).
"""
import argparse, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))

NOTES = {
    "r36s-v26": "R36S V2.6(0712) / R36SX v2.6 (640x480)",
    "gb350": "GB350 (640x480)",
    "sf3000": "SF3000 (854x480, rotated panel)",
    "sf3000hd-nohdmi": "SF3000HD without HDMI (960x540, rotated panel)",
    "sf3500": "SF3500 (960x540, rotated panel)",
    "r36sx-v27-r36hd": "R36SX v2.7 / R36HD - EXPERIMENTAL: boots the v2.6 boot files",
    "sf3000-hd": "SF3000 HD - EXPERIMENTAL: SF3500 kernel with its own DTB/AVP",
    "sf3100": "SF3100 - EXPERIMENTAL: SF3500 kernel with its own DTB/AVP",
}

EXT4_OPTS = ["-O", "^metadata_csum,^metadata_csum_seed,^64bit,^orphan_file", "-E", "lazy_itable_init=0"]

CUBEVOL_SH = """#!/bin/sh
# Vendor input/volume/battery daemon, respawned by init (see /etc/inittab).
export LD_LIBRARY_PATH=/mnt/sdcard/opendingux-hc/vendor/lib
exec /mnt/sdcard/opendingux-hc/vendor/cubevol
"""


def run(*cmd, **kw):
    subprocess.run(cmd, check=True, **kw)


def build_device(name, args):
    note = NOTES[name]
    vend = os.path.join(args.vendor, name)
    outdir = os.path.join(args.out, name)
    sd = os.path.join(outdir, "sdcard")
    shutil.rmtree(outdir, ignore_errors=True)
    os.makedirs(sd)
    sdsrc = os.path.join(args.target_dir, "usr", "share", "opendingux-hc", "sd")

    cub = os.path.join(sd, "cubegm")
    os.makedirs(cub)
    for n in os.listdir(os.path.join(vend, "cubegm")):
        shutil.copy2(os.path.join(vend, "cubegm", n), cub)
    shutil.copy2(os.path.join(sdsrc, "cubegm", "icube.sh"), cub)
    shutil.copy2(os.path.join(sdsrc, "cubegm", "icube"), cub)
    run("dd", "if=/dev/zero", "of=" + os.path.join(cub, "pagefile.sys"), "bs=1M", "count=128",
        stderr=subprocess.DEVNULL)
    run("mkswap", os.path.join(cub, "pagefile.sys"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    # rootfs/etc is bound over /etc by the initramfs: its own /etc plus the
    # rcK shutdown hook and a respawned cubevol.  S99app must not run again.
    etc = os.path.join(sd, "rootfs", "etc")
    shutil.copytree(os.path.join(vend, "etc"), etc)
    os.remove(os.path.join(etc, "init.d", "S99app"))
    shutil.copy2(os.path.join(sdsrc, "rootfs-etc", "init.d", "rcK"), os.path.join(etc, "init.d", "rcK"))
    with open(os.path.join(etc, "inittab"), "a") as f:
        f.write("\n# OpenDingux-HC: vendor input/volume/battery daemon\n"
                "null::respawn:/bin/sh /mnt/sdcard/opendingux-hc/vendor/cubevol.sh\n")

    hcd = os.path.join(sd, "opendingux-hc")
    os.makedirs(os.path.join(hcd, "log"))
    for f in ("launch.sh", "teardown.sh", "config.txt"):
        shutil.copy2(os.path.join(sdsrc, "opendingux-hc", f), hcd)
    shutil.copytree(os.path.join(vend, "cubevol"), os.path.join(hcd, "vendor"))
    with open(os.path.join(hcd, "vendor", "cubevol.sh"), "w") as f:
        f.write(CUBEVOL_SH)
    shutil.copy2(args.rootfs, os.path.join(hcd, "rootfs.ext4"))
    data = os.path.join(hcd, "data.ext4")
    run("truncate", "-s", "%dM" % args.data_mb, data)
    run("mkfs.ext4", "-q", "-F", "-L", "hcdata", *EXT4_OPTS, data)

    for d in ("apps", "roms"):
        os.makedirs(os.path.join(sd, d))
    os.makedirs(os.path.join(sd, "retroarch"))
    with open(os.path.join(sd, "OpenDingux-HC.txt"), "w") as f:
        f.write("OpenDingux-HC for %s\n\n" % note)
        f.write("Put OpenDingux .opk applications in /apps and games in /roms.\n")
        f.write("Settings: /opendingux-hc/config.txt   Logs: /opendingux-hc/log/\n")
        f.write("FN+START: quit the running app   FN+SELECT+START (2 s): power off\n")
    for root, dirs, files in os.walk(sd):
        for n in files:
            os.chmod(os.path.join(root, n), 0o644)

    zip_path = os.path.join(args.out, name + ".zip")
    if os.path.exists(zip_path):
        os.remove(zip_path)
    run("zip", "-q", "-r", "-0" if args.fast else "-6", zip_path, ".", cwd=sd)

    if args.no_img:
        print("%-18s %s" % (name, note))
        return
    img = os.path.join(args.out, name + ".img")
    # Apparent size: data.ext4 is sparse here but fully allocated on FAT.
    used = int(subprocess.run(["du", "-sm", "--apparent-size", sd], capture_output=True,
                              text=True).stdout.split()[0])
    part_mb = max(int(used * 1.05) + args.free_mb, 512)
    total_mb = part_mb + 4
    if os.path.exists(img):
        os.remove(img)
    run("truncate", "-s", "%dM" % total_mb, img)
    run("sfdisk", "-q", img, input=b"label: dos\nstart=8192, type=c, bootable\n")
    fat = img + ".fat"
    run("truncate", "-s", "%dM" % part_mb, fat)
    run("mkfs.vfat", "-F", "32", "-n", "OD-HC", fat, stdout=subprocess.DEVNULL)
    entries = [os.path.join(sd, e) for e in sorted(os.listdir(sd))]
    run("mcopy", "-s", "-i", fat, *entries, "::/")
    run("dd", "if=" + fat, "of=" + img, "bs=1M", "seek=4", "conv=notrunc", stderr=subprocess.DEVNULL)
    os.remove(fat)
    print("%-18s %s  (%d MB image)" % (name, note, total_mb))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--target-dir", required=True)
    ap.add_argument("--rootfs", required=True)
    ap.add_argument("--vendor", required=True, help="output of extract_vendor.py")
    ap.add_argument("--out", required=True)
    ap.add_argument("--data-mb", type=int, default=512)
    ap.add_argument("--free-mb", type=int, default=512)
    ap.add_argument("--fast", action="store_true", help="store zip uncompressed")
    ap.add_argument("--no-img", action="store_true", help="only write sdcard/ and .zip")
    ap.add_argument("devices", nargs="*")
    args = ap.parse_args()
    args.out = os.path.abspath(args.out)
    for d in args.devices or list(NOTES):
        if d not in NOTES:
            sys.exit("unknown device %s (known: %s)" % (d, ", ".join(NOTES)))
        build_device(d, args)


if __name__ == "__main__":
    main()
