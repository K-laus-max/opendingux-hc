#!/usr/bin/env python3
"""Assemble OpenDingux-HC SD cards for HiChip HC16xx handhelds.

Usage:
  mksd.py --target-dir <buildroot output/target> --rootfs <rootfs.squashfs>
          --vendor <vendor dir> --out <dir> [device ...]

For each device it writes <out>/<device>/sdcard/ (copy these files onto a
FAT32 card) and <device>.zip.

The vendor bootloader in SPI flash loads cubegm/{vmlinux.uImage, dtb.bin,
avp.uImage, xgame-logo.bmp} (or the advapi32.dll / Bubbles.scr /
ApplicationFrame.dll names on 128 MB boards) from the card.  The kernel's
initramfs then runs cubegm/icube.sh, which starts OpenDingux-HC.  Vendor files
come from vendor/<device>/ (see extract_vendor.py).
"""
import argparse, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))

NOTES = {
    "r36s-v26": "R36S V2.6(0712) / R36SX v2.6 (640x480)",
    "gb350": "GB350 (640x480)",
    "m18-pro": "M18 Pro (640x480)",
    "sf3000": "SF3000 (854x480, rotated panel)",
    "sf3000hd-nohdmi": "SF3000HD without HDMI (960x540, rotated panel)",
    "sf3500": "SF3500 (960x540, rotated panel)",
    "r36sx-v27-r36hd": "R36SX v2.7 / R36HD - EXPERIMENTAL: boots the v2.6 boot files",
    "sf3000-hd": "SF3000 HD - EXPERIMENTAL: SF3500 kernel with its own DTB/AVP",
    "sf3100": "SF3100 - EXPERIMENTAL: SF3500 kernel with its own DTB/AVP",
    "a3101-m8": "A3101 HDMI stick M8 / 066 EM - EXPERIMENTAL: R36SX v2.6 kernel, USB pad",
    "a3101-m15pro": "A3101 HDMI stick M15 Pro - EXPERIMENTAL: R36SX v2.6 kernel, USB pad",
}

# config.txt defaults that differ per device.
CONFIG = {
    # HDMI only: render 16:9 and let the display engine scale it up.
    "a3101-m8": {"HCFB_PANEL": "854x480"},
    "a3101-m15pro": {"HCFB_PANEL": "854x480"},
}

CUBEVOL_SH = """#!/bin/sh
# Vendor input/volume/battery daemon, respawned by init (see /etc/inittab).
export LD_LIBRARY_PATH=/mnt/sdcard/opendingux-hc/vendor/lib
exec /mnt/sdcard/opendingux-hc/vendor/cubevol
"""


def run(*cmd, **kw):
    subprocess.run(cmd, check=True, **kw)


MMZ0_KEEP = 2 << 20     # display engine allocates mm-vc-fb-size (~1.7 MB)
FB_HEADER = 0x1000      # buffer-header-size of the static hcfb buffer


def reclaim_memory(dtb):
    """Hand memory the vendor reserves for features we do not use to Linux.

    - avp.uImage allocates from mmz0 only for the display engine
      (mm-vc-fb-size, ~1.7 MB) and for video decoding/capture; audio uses
      mmz1 (kshm).  Keep 2 MB of mmz0, add the rest as a second Linux memory
      bank and disable the video engine.  Only when mmz0 is the top region.
    - The static framebuffer (shared by Linux fb0 and the AVP boot-fb0) is
      sized for 720x1280 x4; keep two panel-sized 32 bpp pages plus the
      header, at the same end address, and extend Linux's first bank.
    """
    dts = subprocess.run(["dtc", "-q", "-I", "dtb", "-O", "dts", dtb], check=True,
                         capture_output=True, text=True).stdout
    mem = re.search(r"\n\tmemory \{[^}]*?reg = <0x00 (0x[0-9a-f]+)>", dts)
    m0 = re.search(r"mmz0 \{[^}]*?reg = <(0x[0-9a-f]+) (0x[0-9a-f]+)>", dts)
    fbs = re.findall(r"buffer-phy-static = <(0x[0-9a-f]+) (0x[0-9a-f]+)>", dts)
    pw = re.search(r"h-active-len = <(0x[0-9a-f]+)>", dts)
    ph = re.search(r"v-active-len = <(0x[0-9a-f]+)>", dts)
    if not (mem and m0 and fbs and pw and ph) or len(set(fbs)) != 1:
        return
    linux_end = int(mem.group(1), 16)
    fb_start, fb_size = (int(x, 16) for x in fbs[0])
    if fb_start != linux_end:
        return
    fb_new = FB_HEADER + int(pw.group(1), 16) * int(ph.group(1), 16) * 4 * 2
    fb_new_start = fb_start + fb_size - fb_new
    banks = "0x00 0x%x" % fb_new_start
    gained = fb_new_start - fb_start
    start, size = int(m0.group(1), 16), int(m0.group(2), 16)
    top = start + size
    bank = (start + MMZ0_KEEP + 0xfff) & ~0xfff
    if size > MMZ0_KEEP and not top & 0xfffff:
        dts = dts.replace(m0.group(0), m0.group(0).replace(m0.group(2), "0x%x" % (bank - start)), 1)
        dts = re.sub(r'(video-engine \{[^}]*?status = )"okay"', r'\1"disabled"', dts, count=1)
        banks += " 0x%x 0x%x" % (bank, top - bank)
        gained += top - bank
    # Linux fb0 boots in a 720x1280 x5120-line mode; make it fit the buffer.
    w, h = int(pw.group(1), 16), int(ph.group(1), 16)
    fb0 = re.search(r"fb0@[0-9a-f]+ \{.*?\n\t\t\};", dts, re.S)
    if fb0:
        node = fb0.group(0)
        for prop, val in (("xres", w), ("yres", h), ("xres_virtual", w), ("yres_virtual", 2 * h)):
            node = re.sub(r"(\t%s = <)0x[0-9a-f]+(>;)" % prop, r"\g<1>0x%x\2" % val, node)
        node = re.sub(r"(\tscale = <)[^>]+(>;)", r"\g<1>0x%x 0x%x 0x%x 0x%x\2" % (w, h, w, h), node)
        dts = dts.replace(fb0.group(0), node)
    dts = dts.replace("buffer-phy-static = <%s %s>" % fbs[0],
                      "buffer-phy-static = <0x%x 0x%x>" % (fb_new_start, fb_new))
    dts = dts.replace(mem.group(0), mem.group(0).replace("0x00 " + mem.group(1), banks), 1)
    run("dtc", "-q", "-I", "dts", "-O", "dtb", "-o", dtb, "-", input=dts.encode())
    print("  %s: +%d MB for Linux" % (os.path.basename(dtb), gained >> 20))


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
    for n in ("dtb.bin", "Bubbles.scr"):
        if os.path.exists(os.path.join(cub, n)):
            reclaim_memory(os.path.join(cub, n))
    shutil.copy2(os.path.join(sdsrc, "cubegm", "icube.sh"), cub)
    shutil.copy2(os.path.join(sdsrc, "cubegm", "icube"), cub)
    # No pagefile.sys: on 128 MB boards the R36 initramfs only runs icube.sh
    # after enabling a swap file it created itself (fallocate + mkswap).

    # rootfs/etc is bound over /etc by the initramfs: its own /etc plus the
    # rcK shutdown hook and a respawned cubevol.  S99app must not run again.
    etc = os.path.join(sd, "rootfs", "etc")
    shutil.copytree(os.path.join(vend, "etc"), etc)
    os.remove(os.path.join(etc, "init.d", "S99app"))
    shutil.copy2(os.path.join(sdsrc, "rootfs-etc", "init.d", "rcK"), os.path.join(etc, "init.d", "rcK"))
    has_cubevol = os.path.exists(os.path.join(vend, "runtime", "cubevol"))
    if has_cubevol:
        with open(os.path.join(etc, "inittab"), "a") as f:
            f.write("\n# OpenDingux-HC: vendor input/volume/battery daemon\n"
                    "null::respawn:/bin/sh /mnt/sdcard/opendingux-hc/vendor/cubevol.sh\n")

    hcd = os.path.join(sd, "opendingux-hc")
    os.makedirs(os.path.join(hcd, "log"))
    for f in ("launch.sh", "teardown.sh", "config.txt"):
        shutil.copy2(os.path.join(sdsrc, "opendingux-hc", f), hcd)
    shutil.copytree(os.path.join(vend, "runtime"), os.path.join(hcd, "vendor"))
    if has_cubevol:
        with open(os.path.join(hcd, "vendor", "cubevol.sh"), "w") as f:
            f.write(CUBEVOL_SH)
    cfg = os.path.join(hcd, "config.txt")
    text = open(cfg).read()
    for k, v in CONFIG.get(name, {}).items():
        text = re.sub(r"(?m)^%s=.*$" % k, "%s=%s" % (k, v), text)
    open(cfg, "w").write(text)
    os.makedirs(os.path.join(hcd, "bin"))
    shutil.copy2(os.path.join(args.target_dir, "usr", "share", "opendingux-hc", "boot", "squashfuse_ll"),
                 os.path.join(hcd, "bin", "squashfuse_ll"))
    # Read-only system image (FUSE-mounted); user data lives in data/ on FAT.
    shutil.copy2(args.rootfs, os.path.join(hcd, "rootfs.squashfs"))
    os.makedirs(os.path.join(hcd, "data"))

    for d in ("apps", "roms"):
        os.makedirs(os.path.join(sd, d))
    os.makedirs(os.path.join(sd, "retroarch"))
    with open(os.path.join(sd, "OpenDingux-HC.txt"), "w") as f:
        f.write("OpenDingux-HC for %s\n\n" % note)
        f.write("Put OpenDingux .opk applications in /apps and games in /roms.\n")
        f.write("Settings: /opendingux-hc/config.txt   Logs: /opendingux-hc/log/\n")
        f.write("Quit the running app: FN+START, or hold SELECT+START (2 s)\n")
        f.write("Power off: hold FN+SELECT+START or L+R+SELECT+START (2 s)\n")
    for root, dirs, files in os.walk(sd):
        for n in files:
            os.chmod(os.path.join(root, n), 0o644)

    zip_path = os.path.join(args.out, name + ".zip")
    if os.path.exists(zip_path):
        os.remove(zip_path)
    run("zip", "-q", "-r", "-0" if args.fast else "-6", zip_path, ".", cwd=sd)

    print("%-18s %s" % (name, note))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--target-dir", required=True)
    ap.add_argument("--rootfs", required=True)
    ap.add_argument("--vendor", required=True, help="output of extract_vendor.py")
    ap.add_argument("--out", required=True)
    ap.add_argument("--fast", action="store_true", help="store zip uncompressed")
    ap.add_argument("devices", nargs="*")
    args = ap.parse_args()
    args.out = os.path.abspath(args.out)
    for d in args.devices or list(NOTES):
        if d not in NOTES:
            sys.exit("unknown device %s (known: %s)" % (d, ", ".join(NOTES)))
        build_device(d, args)


if __name__ == "__main__":
    main()
