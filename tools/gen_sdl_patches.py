#!/usr/bin/env python3
"""Generate the hcfb driver patches for OpenDingux SDL 1.2 and SDL 2.

Usage: gen_sdl_patches.py <SDL12 tree> <SDL2 tree (OD patches applied)>

Each tree is copied, edited, and diffed with `diff -ruN` so the result is a
plain -p1 patch that Buildroot applies after the OpenDingux ones.
"""
import os, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "src", "hcfb")
PATCHES = os.path.join(HERE, "..", "patches")


def edit(path, old, new, count=1):
    s = open(path).read()
    if s.count(old) < 1:
        sys.exit("anchor not found in %s: %r" % (path, old[:60]))
    s = s.replace(old, new, count)
    open(path, "w").write(s)


def make_patch(pristine, name, mutate):
    tmp = tempfile.mkdtemp()
    a = os.path.join(tmp, "a")
    b = os.path.join(tmp, "b")
    shutil.copytree(pristine, a, symlinks=True, ignore=shutil.ignore_patterns(".git"))
    shutil.copytree(pristine, b, symlinks=True, ignore=shutil.ignore_patterns(".git"))
    mutate(b)
    out = subprocess.run(["diff", "-ruN", "a", "b"], cwd=tmp, capture_output=True, text=True).stdout
    shutil.rmtree(tmp)
    os.makedirs(os.path.dirname(name), exist_ok=True)
    with open(name, "w") as f:
        f.write("Add the hcfb video driver for HiChip HC16xx handhelds (OpenDingux-HC).\n\n")
        f.write(out)
    print("wrote", name, len(out.splitlines()), "lines")


CONF_FUNC = r'''
dnl HiChip HC16xx framebuffer (OpenDingux-HC)
CheckHCFB()
{
    AC_ARG_ENABLE(video-hcfb,
[AS_HELP_STRING([--enable-video-hcfb], [use HiChip hcfb video driver [default=no]])],
                  , enable_video_hcfb=no)
    if test x$enable_video = xyes -a x$enable_video_hcfb = xyes; then
        AC_DEFINE(SDL_VIDEO_DRIVER_HCFB, 1, [ ])
        SOURCES="$SOURCES $srcdir/src/video/hcfb/*.c"
        have_video=yes
    fi
}
'''


def sdl12(b):
    d = os.path.join(b, "src", "video", "hcfb")
    os.makedirs(d)
    shutil.copy(os.path.join(SRC, "hcfb_common.h"), d)
    shutil.copy(os.path.join(SRC, "sdl12", "SDL_hcfbvideo.c"), d)
    conf = os.path.join(b, "configure.in")
    edit(conf, "dnl Find the KMSDRM libraries\n", CONF_FUNC.replace("AS_HELP_STRING", "AC_HELP_STRING") + "\ndnl Find the KMSDRM libraries\n")
    edit(conf, "        CheckFBCON\n        CheckKMSDRM\n", "        CheckFBCON\n        CheckHCFB\n        CheckKMSDRM\n")
    edit(os.path.join(b, "include", "SDL_config.h.in"), "#undef SDL_VIDEO_DRIVER_KMSDRM\n",
         "#undef SDL_VIDEO_DRIVER_KMSDRM\n#undef SDL_VIDEO_DRIVER_HCFB\n")
    edit(os.path.join(b, "src", "video", "SDL_sysvideo.h"), "#if SDL_VIDEO_DRIVER_KMSDRM\nextern VideoBootStrap KMSDRM_bootstrap;",
         "#if SDL_VIDEO_DRIVER_HCFB\nextern VideoBootStrap HCFB_bootstrap;\n#endif\n#if SDL_VIDEO_DRIVER_KMSDRM\nextern VideoBootStrap KMSDRM_bootstrap;")
    edit(os.path.join(b, "src", "video", "SDL_video.c"), "#if SDL_VIDEO_DRIVER_KMSDRM\n\t&KMSDRM_bootstrap,",
         "#if SDL_VIDEO_DRIVER_HCFB\n\t&HCFB_bootstrap,\n#endif\n#if SDL_VIDEO_DRIVER_KMSDRM\n\t&KMSDRM_bootstrap,")


def sdl2(b):
    d = os.path.join(b, "src", "video", "hcfb")
    os.makedirs(d)
    shutil.copy(os.path.join(SRC, "hcfb_common.h"), d)
    shutil.copy(os.path.join(SRC, "sdl2", "SDL_hcfbvideo.c"), d)
    conf = os.path.join(b, "configure.ac")
    edit(conf, "dnl rcg04172001 Set up the Null video driver.\n", CONF_FUNC + "\ndnl rcg04172001 Set up the Null video driver.\n")
    # Linux host section: the first "CheckDummyVideo\n        CheckOffscreenVideo" after *-*-linux*.
    s = open(conf).read()
    i = s.index("*-*-linux*|*-*-uclinux*")
    j = s.index("        CheckDummyVideo\n        CheckOffscreenVideo\n", i)
    s = s[:j] + "        CheckHCFB\n" + s[j:]
    open(conf, "w").write(s)
    edit(os.path.join(b, "include", "SDL_config.h.in"), "#undef SDL_VIDEO_DRIVER_KMSDRM\n",
         "#undef SDL_VIDEO_DRIVER_KMSDRM\n#undef SDL_VIDEO_DRIVER_HCFB\n")
    edit(os.path.join(b, "src", "video", "SDL_sysvideo.h"), "extern VideoBootStrap DUMMY_bootstrap;",
         "extern VideoBootStrap HCFB_bootstrap;\nextern VideoBootStrap DUMMY_bootstrap;")
    s = open(os.path.join(b, "src", "video", "SDL_video.c")).read()
    i = s.index("static VideoBootStrap *bootstrap[] = {\n")
    k = i + len("static VideoBootStrap *bootstrap[] = {\n")
    s = s[:k] + "#if SDL_VIDEO_DRIVER_HCFB\n    &HCFB_bootstrap,\n#endif\n" + s[k:]
    open(os.path.join(b, "src", "video", "SDL_video.c"), "w").write(s)


if __name__ == "__main__":
    make_patch(sys.argv[1], os.path.join(PATCHES, "sdl", "0100-add-hcfb-video-driver.patch"), sdl12)
    make_patch(sys.argv[2], os.path.join(PATCHES, "sdl2", "0100-add-hcfb-video-driver.patch"), sdl2)
