#!/usr/bin/env python3
"""Generate Buildroot packages for libretro cores (package/libretro-*/).

Usage: gen_cores.py        (pins every core to its current upstream HEAD)

The core set is what the libretro buildbot builds for OpenDingux Beta
(dingux/mips32-odbeta: RG350-class MIPS handhelds, comparable to HC16xx).
Build settings come from each repository's .gitlab-ci.yml odbeta job
(.core-defs, job variables and parallel matrix), but the cores are compiled
with the OpenDingux-HC toolchain so no Ingenic-only instructions end up in
them.  pcsx_rearmed is packaged separately (MIPS-host lightrec fixes).
"""
import os, re, subprocess, sys, urllib.request
import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.join(HERE, "..", "package")

GH = "https://github.com/"
GL = "https://git.libretro.com/libretro/"
# Repositories of the odbeta cores (one repository may provide several).
REPOS = [
    GH + "libretro/libretro-2048",
    GH + "libretro/81-libretro",
    GH + "libretro/a5200",
    GL + "arduous",
    GH + "libretro/libretro-atari800",
    GH + "libretro/bk-emulator",
    GH + "libretro/blastem",
    GH + "libretro/cannonball",
    GH + "libretro/libretro-chailove",
    GL + "clownmdemu-libretro",
    GH + "mittonk/dice-libretro",
    GH + "libretro/Dinothawr",
    GH + "libretro/ecwolf",
    GH + "libretro/fbalpha2012_cps1",
    GH + "libretro/fbalpha2012_cps2",
    GH + "libretro/fbalpha2012_neogeo",
    GH + "libretro/libretro-fceumm",
    GH + "libretro/FreeChaF",
    GH + "libretro/fuse-libretro",
    GH + "libretro/gambatte-libretro",
    GH + "drhelius/Gearboy",
    GH + "drhelius/Gearsystem",
    GH + "libretro/Genesis-Plus-GX",
    GH + "libretro/Genesis-Plus-GX-Wide",
    GH + "libretro/libretro-gme",
    GH + "libretro/gong",
    GH + "libretro/gpsp",
    GH + "libretro/gw-libretro",
    GH + "libretro/libretro-handy",
    GH + "libretro/jumpnbump-libretro",
    GH + "timoinutilis/lowres-nx",
    GH + "libretro/libretro-lutro",
    GH + "libretro/mame2003-libretro",
    GH + "libretro/mame2003-plus-libretro",
    GH + "libretro/beetle-pce-fast-libretro",
    GH + "libretro/beetle-wswan-libretro",
    GL + "mgba",
    GH + "libretro/mrboom-libretro",
    GL + "Mu",
    GH + "nbarkhina/numero",
    GH + "libretro/nxengine-libretro",
    GH + "libretro/libretro-o2em",
    GH + "libretro/picodrive",
    GH + "libretro/libretro-pocketcdg",
    GH + "libretro/PokeMini",
    GH + "libretro/potator",
    GH + "libretro/libretro-prboom",
    GH + "libretro/prosystem-libretro",
    GH + "libretro/quasi88-libretro",
    GH + "libretro/QuickNES_Core",
    GH + "libretro/RACE",
    GH + "libretro/retro8",
    GH + "libretro/snes9x2005",
    GL + "SquirrelJME",
    GH + "libretro/stella2014-libretro",
    GH + "celerizer/tamalibretro",
    GL + "tic80",
    GH + "libretro/tyrquake",
    GH + "libretro/uw8-libretro",
    GH + "libretro/vice-libretro",
    GH + "libretro/vitaquake2",
    GH + "libretro/xmil-libretro",
    GH + "libretro/xrick-libretro",
    GL + "anarch-libretro",
    GL + "Ardens",
    GL + "dosbox-pure",
    GL + "gam4980",
    GH + "drhelius/Gearcoleco",
    GH + "drhelius/Geargrafx",
    GH + "drhelius/Gearlynx",
    GH + "drhelius/Geartowns",
    GH + "kurtjd/jaxe",
    GL + "McSoftServe",
    GH + "libretro/libretro-minivmac",
    GL + "mojozork",
    GL + "pd777",
    GL + "tia",
    GL + "vaporspec",
    GL + "wasm4",
]

# Cores left out on purpose (reason).
EXCLUDE = {
}

# Faster upstream mirrors of slow git.libretro.com repositories (same commits).
MIRROR = {
    GL + "tic80": GH + "nesbox/TIC-80",
}

# Extra build steps that live in CI before_script hooks, and local tweaks.
SPECIAL = {
    # its gcw0 target strips with a hard-coded /opt/gcw0-toolchain path
    # bundled Lua expects AR to include the operation ("ar rcu")
    "lutro": dict(margs=' AR="$(TARGET_AR) rcu" RANLIB="$(TARGET_RANLIB)"'),
    "dosbox_pure": dict(margs=' STRIPCMD="$(TARGET_STRIP) --strip-all"'),
    # tic80 .js-patch: no full fenv in small libcs, POOR_CLIB code paths.
    "tic80": dict(
        hook="""define LIBRETRO_TIC80_FENV_GUARD
	$(SED) 's|#include <fenv.h>|#if __has_include(<fenv.h>)\\n#include <fenv.h>\\n#endif|' \\
		$(@D)/core/vendor/quickjs/quickjs.c
endef
LIBRETRO_TIC80_POST_PATCH_HOOKS += LIBRETRO_TIC80_FENV_GUARD
""",
        # gcc 12 (mips) VRP never finishes on miniaudio in src/ext/fft.c
        cmake=' -DCMAKE_C_FLAGS_RELEASE="-DPOOR_CLIB -fno-tree-vrp"'),
}


def head(url):
    out = subprocess.run(["git", "ls-remote", url + ".git", "HEAD"], capture_output=True,
                         text=True, timeout=60).stdout
    return out.split()[0] if out else None


def ci_yaml(url, sha):
    if url.startswith(GH):
        raw = "https://raw.githubusercontent.com/%s/%s/.gitlab-ci.yml" % (url[len(GH):], sha)
    else:
        raw = url + "/-/raw/%s/.gitlab-ci.yml" % sha
    text = urllib.request.urlopen(raw, timeout=60).read().decode()
    # GitLab-only tags that PyYAML does not know.
    text = re.sub(r"!reference \[[^\]]*\]", "''", text)
    return yaml.safe_load(text)


def odbeta_builds(ci):
    """[(vars, template)] for every odbeta job (expanding parallel matrices)."""
    builds = []
    for name, job in ci.items():
        if not isinstance(job, dict) or name.startswith("."):
            continue
        ext = job.get("extends", [])
        ext = [ext] if isinstance(ext, str) else ext
        tmpl = [e for e in ext if e.startswith(".libretro-dingux-odbeta") and "mips32" in e]
        if not tmpl:
            continue
        base = {}
        for e in ext:
            v = ci.get(e, {}) if isinstance(ci.get(e), dict) else {}
            base.update(v.get("variables", {}) or {})
        base.update(job.get("variables", {}) or {})
        matrix = ((job.get("parallel") or {}).get("matrix")) or [{}]
        for m in matrix:
            v = dict(base)
            v.update({k: (x[0] if isinstance(x, list) else x) for k, x in m.items()})
            builds.append((v, tmpl[0]))
    return builds


MK = """################################################################################
#
# libretro-{name}
#
################################################################################

LIBRETRO_{VAR}_VERSION = {sha}
LIBRETRO_{VAR}_SITE = {url}.git
LIBRETRO_{VAR}_SITE_METHOD = git
LIBRETRO_{VAR}_GIT_SUBMODULES = YES
LIBRETRO_{VAR}_LICENSE = see upstream
LIBRETRO_{VAR}_DEPENDENCIES = libretro-core-info

define LIBRETRO_{VAR}_BUILD_CMDS
	$(TARGET_MAKE_ENV) {env}$(MAKE) -C $(@D)/{path} -f {makefile} platform=gcw0 \\
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"{args}
endef

define LIBRETRO_{VAR}_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/{path}/{core}_libretro.so $(@D)/{core}_libretro.so)) \\
		$(TARGET_DIR)/usr/lib/libretro/{core}_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/{core}_libretro.so
endef

$(eval $(generic-package))
"""

CMAKE_MK = """################################################################################
#
# libretro-{name}
#
################################################################################

LIBRETRO_{VAR}_VERSION = {sha}
LIBRETRO_{VAR}_SITE = {url}.git
LIBRETRO_{VAR}_SITE_METHOD = git
LIBRETRO_{VAR}_GIT_SUBMODULES = YES
LIBRETRO_{VAR}_LICENSE = see upstream
LIBRETRO_{VAR}_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)
{hook}
define LIBRETRO_{VAR}_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) {env}$(BR2_CMAKE) {src} -Bbuild-odhc {args} \\
		-DCMAKE_BUILD_TYPE=Release \\
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \\
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) {cflags}" \\
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) {cxxflags}"{special}
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target {core}_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_{VAR}_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/{src} -name {core}_libretro.so | head -n1) \\
		$(TARGET_DIR)/usr/lib/libretro/{core}_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/{core}_libretro.so
endef

$(eval $(generic-package))
"""


def tune(flags):
    """CI flags minus the CPU selection (the toolchain targets the 74Kc)."""
    return " ".join(f for f in str(flags).split() if not f.startswith(("-march=", "-mtune=")))


CFG = """config BR2_PACKAGE_LIBRETRO_{VAR}
	bool "libretro-{name}"
	depends on BR2_INSTALL_LIBSTDCPP
	select BR2_PACKAGE_LIBRETRO_CORE_INFO
	help
	  {core} libretro core ({url}).
"""

CI_ONLY = {"CORENAME", "MAKEFILE", "MAKEFILE_PATH", "STRIP_CORE_LIB", "CC", "CXX", "STRIP",
           "platform", "GIT_SUBMODULE_STRATEGY", "GIT_DEPTH", "CORE_ARGS", "EXTRA_PATH",
           "JNI_PATH", "CMAKE_SOURCE_ROOT", "DINGUX_CFLAGS", "DINGUX_CXXFLAGS", "LIBNAME",
           "BUILD_DIR", "ARCH"}


def main():
    wanted = set(sys.argv[1:])
    menu, frag = [], []
    for url in REPOS:
        sha = head(url)
        if not sha:
            print("!! %s: unreachable" % url)
            continue
        try:
            builds = odbeta_builds(ci_yaml(url, sha))
        except Exception as e:  # noqa: BLE001 - report and continue
            print("!! %s: %s" % (url, e))
            continue
        if not builds:
            print("!! %s: no odbeta job" % url)
        for v, tmpl in builds:
            core = v.get("CORENAME")
            core = str(core) if core is not None else None
            if not core or (wanted and core not in wanted):
                continue
            if core in EXCLUDE:
                print("-- %s excluded: %s" % (core, EXCLUDE[core]))
                continue
            name = core.replace("_", "-")
            var = name.upper().replace("-", "_")
            extra = {k: str(x) for k, x in v.items() if k not in CI_ONLY and not k.startswith("CI_")}
            env = "".join('%s="%s" ' % kv for kv in sorted(extra.items()))
            args = "".join(" \\\n\t\t%s" % a.replace("$", "$$") for a in str(v.get("CORE_ARGS", "")).split() if a)
            d = os.path.join(PKG, "libretro-" + name)
            os.makedirs(d, exist_ok=True)
            fmt = dict(name=name, VAR=var, sha=sha, url=MIRROR.get(url, url), core=core, env=env, args=args,
                       makefile=v.get("MAKEFILE", "Makefile"),
                       path=str(v.get("MAKEFILE_PATH", ".")).rstrip("/") or ".",
                       )
            fmt["args"] += SPECIAL.get(core, {}).get("margs", "")
            if "cmake" in tmpl:
                sp = SPECIAL.get(core, {})
                fmt.update(src=str(v.get("CMAKE_SOURCE_ROOT", ".")).rstrip("/") or ".",
                           args=" ".join(str(v.get("CORE_ARGS", "")).split()).replace("$", "$$"),
                           cflags=tune(v.get("DINGUX_CFLAGS", "-fomit-frame-pointer -ffast-math")),
                           cxxflags=tune(v.get("DINGUX_CXXFLAGS", "-fomit-frame-pointer -ffast-math")),
                           hook=sp.get("hook", ""), special=sp.get("cmake", ""))
                mk = CMAKE_MK.format(**fmt)
            else:
                mk = MK.format(**fmt)
            open(os.path.join(d, "libretro-%s.mk" % name), "w").write(mk)
            open(os.path.join(d, "Config.in"), "w").write(CFG.format(**fmt))
            menu.append(name)
            frag.append("BR2_PACKAGE_LIBRETRO_%s=y" % var)
            print("%-22s %s %s -f %s %s" % (core, sha[:10], fmt["path"], fmt["makefile"], env + args.replace("\\\n\t\t", "")))
    with open(os.path.join(PKG, "Config.in.cores"), "w") as f:
        f.write('menu "libretro cores"\n')
        f.write('\tsource "$BR2_EXTERNAL_OPENDINGUX_HC_PATH/package/libretro-core-info/Config.in"\n')
        for n in sorted(menu):
            f.write('\tsource "$BR2_EXTERNAL_OPENDINGUX_HC_PATH/package/libretro-%s/Config.in"\n' % n)
        f.write("endmenu\n")
    with open(os.path.join(HERE, "cores.fragment"), "w") as f:  # lines for opendingux_hc_defconfig
        f.write("\n".join(sorted(frag)) + "\n")


if __name__ == "__main__":
    main()
