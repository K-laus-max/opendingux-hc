#!/usr/bin/env python3
"""Count Ingenic XBurst-only instructions (SPECIAL2 lx*/MXU) in MIPS ELF files.

Usage: scan_ingenic.py <file|dir>...   Exit status 1 if any file contains them.
Only executable sections are scanned (SHF_EXECINSTR).
"""
import os, struct, sys

def scan(path):
    d = open(path, "rb").read()
    if d[:4] != b"\x7fELF" or d[4] != 1 or d[5] != 1 or struct.unpack_from("<H", d, 18)[0] != 8:
        return None
    shoff, = struct.unpack_from("<I", d, 0x20)
    shentsize, shnum = struct.unpack_from("<HH", d, 0x2e)
    bad = 0
    for i in range(shnum):
        s = struct.unpack_from("<IIIIIIIIII", d, shoff + i * shentsize)
        if s[1] != 1 or not (s[2] & 4):  # PROGBITS + EXECINSTR
            continue
        for off in range(s[4], s[4] + s[5] - 3, 4):
            w, = struct.unpack_from("<I", d, off)
            if w >> 26 != 0x1c:
                continue
            f = w & 0x3f
            # Standard MIPS32r2 SPECIAL2: madd(u) 0/1, mul 2, msub(u) 4/5, clz/clo 0x20/0x21, sdbbp 0x3f
            if f not in (0, 1, 2, 4, 5, 0x20, 0x21, 0x3f):
                bad += 1
    return bad

total = 0
for arg in sys.argv[1:]:
    paths = [os.path.join(r, n) for r, _, fs in os.walk(arg) for n in fs] if os.path.isdir(arg) else [arg]
    for p in paths:
        if os.path.islink(p) or not os.path.isfile(p):
            continue
        n = scan(p)
        if n:
            print("%6d %s" % (n, p))
            total += 1
print("files with XBurst-only instructions:", total)
sys.exit(1 if total else 0)
