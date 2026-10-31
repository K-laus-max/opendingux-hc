#!/usr/bin/env python3
"""Extract the minimal vendor files OpenDingux-HC needs from stock SD backups.

Usage: extract_vendor.py <extracted stock backups dir> <vendor out dir> [device ...]

Per device this writes vendor/<device>/:
  cubegm/   boot files loaded by the SPI bootloader (kernel, DTB, AVP, logo,
            and the 128 MB alias set when present)
  etc/      /etc of the kernel's built-in initramfs (bound over /etc by S99app
            when the card has rootfs/etc), symlinks dropped
  runtime/  vendor input/volume/battery daemon (cubevol) and the full busybox
            of the stock rootfs (the initramfs busybox only has 54 applets),
            with the libraries they need
"""
import gzip, os, shutil, struct, sys

BOOT = ["app.uImage", "vmlinux.uImage", "dtb.bin", "avp.uImage", "xgame-logo.bmp", "cubepoweroff.bmp",
        "advapi32.dll", "Bubbles.scr", "ApplicationFrame.dll"]
ALIAS = ["advapi32.dll", "Bubbles.scr", "ApplicationFrame.dll"]

# device: (stock dir, kernel donor dir or None, donor provides "all" boot files or "kernel")
DEVICES = {
    "r36s-v26": ("R36SX_v2.6/R36SX V2.6 (0712) Minimal Backup", None, None),
    "gb350": ("GB350/GB350", None, None),
    "m18-pro": ("M18_Pro/M18_Pro", None, None),
    "sf3000": ("SF3000/SF3000_sdcard", None, None),
    "sf3000hd-nohdmi": ("SF3000HD_without_HDMI/SF3000_new_sdcard", None, None),
    "sf3500": ("SF3500/SF3500_sdcard", None, None),
    # Stock kernels of these are encrypted (no inspectable initramfs, no
    # icube.sh hook): boot a plain kernel from a compatible board instead.
    "r36sx-v27-r36hd": ("R36SX_v2.7/R36SX V2.7 Minimal Backup",
                        "R36SX_v2.6/R36SX V2.6 (0712) Minimal Backup", "all"),
    "sf3000-hd": ("SF3000_HD/SF3000_HD_sdcard_v1.1", "SF3500/SF3500_sdcard", "kernel"),
    "sf3100": ("SF3100/SF3100_sdcard", "SF3500/SF3500_sdcard", "kernel"),
    # HDMI game sticks (A3101): plain kernels without FUSE, and no cubevol
    # (USB pads).  Boot the R36SX v2.6 kernels (FUSE, icube.sh hook) with the
    # stick's own DTB/AVP/app loader; runtime busybox from the donor rootfs.
    "a3101-m8": ("M8_A3101/M8", "R36SX_v2.6/R36SX V2.6 (0712) Minimal Backup", "kernel"),
    "a3101-m15pro": ("M15_Pro/M15_Pro", "R36SX_v2.6/R36SX V2.6 (0712) Minimal Backup", "kernel"),
}
NO_CUBEVOL = {"a3101-m8", "a3101-m15pro"}


def elf_needed(path):
    """DT_NEEDED entries of a 32-bit little-endian ELF."""
    d = open(path, "rb").read()
    if d[:4] != b"\x7fELF" or d[4] != 1 or d[5] != 1:
        return []
    shoff, = struct.unpack_from("<I", d, 0x20)
    shentsize, shnum = struct.unpack_from("<HH", d, 0x2e)
    secs = [struct.unpack_from("<IIIIIIIIII", d, shoff + i * shentsize) for i in range(shnum)]
    dyn = [s for s in secs if s[1] == 6]  # SHT_DYNAMIC
    if not dyn:
        return []
    _, _, _, _, off, size, link, _, _, _ = dyn[0]
    stroff = secs[link][4]
    out = []
    for i in range(0, size, 8):
        tag, val = struct.unpack_from("<iI", d, off + i)
        if tag == 0:
            break
        if tag == 1:  # DT_NEEDED
            end = d.index(b"\0", stroff + val)
            out.append(d[stroff + val:end].decode())
    return out


def initramfs_files(uimage):
    """Yield (name, mode, data) from the newc cpio built into a gzip uImage."""
    raw = open(uimage, "rb").read()
    if raw[:4] != b"\x27\x05\x19\x56":
        raise ValueError("%s: not a plain uImage (encrypted?)" % uimage)
    body = gzip.decompress(raw[64:])
    pos = 0
    while True:
        pos = body.find(b"070701", pos)
        hdr = body[pos + 6:pos + 110]
        if len(hdr) == 104 and all(c in b"0123456789abcdefABCDEF" for c in hdr):
            n = int(body[pos + 94:pos + 102], 16)
            if body[pos + 110:pos + 110 + n - 1] == b".":
                break
        pos += 6
    while True:
        f = [int(body[pos + 6 + 8 * i:pos + 14 + 8 * i], 16) for i in range(13)]
        mode, fsize, nsize = f[1], f[6], f[11]
        name = body[pos + 110:pos + 110 + nsize - 1].decode()
        dstart = (pos + 110 + nsize + 3) & ~3
        data = body[dstart:dstart + fsize]
        pos = (dstart + fsize + 3) & ~3
        if name == "TRAILER!!!":
            return
        yield name, mode, data


def extract(stock, out, name):
    sdir, kdir, kmode = DEVICES[name]
    src = os.path.join(stock, sdir)
    donor = os.path.join(stock, kdir) if kdir else src
    dst = os.path.join(out, name)
    shutil.rmtree(dst, ignore_errors=True)

    cub = os.path.join(dst, "cubegm")
    os.makedirs(cub)
    for n in BOOT:
        from_donor = kmode == "all" or (kmode == "kernel" and n in ("vmlinux.uImage", "advapi32.dll"))
        p = os.path.join(donor if from_donor and n not in ("xgame-logo.bmp", "cubepoweroff.bmp") else src,
                         "cubegm", n)
        if os.path.exists(p):
            shutil.copy2(p, cub)
    if not all(os.path.exists(os.path.join(cub, n)) for n in ALIAS):
        for n in ALIAS:
            if os.path.exists(os.path.join(cub, n)):
                os.remove(os.path.join(cub, n))

    etc = os.path.join(dst, "etc")
    for fname, mode, data in initramfs_files(os.path.join(cub, "vmlinux.uImage")):
        if not fname.startswith("etc/"):
            continue
        target = os.path.join(dst, fname)
        kind = mode & 0o170000
        if kind == 0o040000:
            os.makedirs(target, exist_ok=True)
        elif kind == 0o100000:
            os.makedirs(os.path.dirname(target), exist_ok=True)
            open(target, "wb").write(data)

    rootfs = os.path.join(donor if name in NO_CUBEVOL else src, "rootfs")
    rt = os.path.join(dst, "runtime")
    os.makedirs(os.path.join(rt, "lib"))
    shutil.copy2(os.path.join(rootfs, "bin", "busybox"), rt)
    todo = elf_needed(os.path.join(rt, "busybox"))
    if name not in NO_CUBEVOL:
        shutil.copy2(os.path.join(rootfs, "usr", "bin", "cubevol"), rt)
        todo += elf_needed(os.path.join(rt, "cubevol"))
    seen = set()
    while todo:
        lib = todo.pop()
        if lib in seen or lib == "ld.so.1":
            continue
        seen.add(lib)
        for d in ("lib", "usr/lib"):
            p = os.path.join(rootfs, d, lib)
            if os.path.exists(p):
                shutil.copy2(os.path.realpath(p), os.path.join(rt, "lib", lib))
                todo += elf_needed(p)
                break
        else:
            sys.exit("%s: library %s not found" % (name, lib))
    print("%-18s etc=%d files, runtime libs: %s" % (
        name, sum(len(f) for _, _, f in os.walk(etc)), " ".join(sorted(seen))))


if __name__ == "__main__":
    stock, out = sys.argv[1], sys.argv[2]
    for n in sys.argv[3:] or list(DEVICES):
        extract(stock, out, n)
