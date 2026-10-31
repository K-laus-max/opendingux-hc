#!/usr/bin/env python3
"""Generate Buildroot packages for libretro cores (package/libretro-*/).

Usage: gen_cores.py            (re-pins every core to its current upstream HEAD)

Build settings come from each core's .gitlab-ci.yml (.core-defs: CORENAME,
MAKEFILE, MAKEFILE_PATH), i.e. exactly what the libretro buildbot uses for
its OpenDingux (platform=gcw0) builds - but compiled with the OpenDingux-HC
toolchain so no Ingenic-only instructions end up in the cores.
"""
import os, re, subprocess, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.join(HERE, "..", "package")

# package suffix: github repo under libretro/
CORES = {
    "fceumm": "libretro-fceumm",
    "gambatte": "gambatte-libretro",
    "gpsp": "gpsp",
    "snes9x2005": "snes9x2005",
    "picodrive": "picodrive",
    "genesis-plus-gx": "Genesis-Plus-GX",
    "mednafen-pce-fast": "beetle-pce-fast-libretro",
    "mednafen-wswan": "beetle-wswan-libretro",
    "race": "RACE",
    "pokemini": "PokeMini",
    "stella2014": "stella2014-libretro",
    "handy": "libretro-handy",
    "prosystem": "prosystem-libretro",
    "mame2003-plus": "mame2003-plus-libretro",
    "fbalpha2012-cps1": "fbalpha2012_cps1",
    "fbalpha2012-cps2": "fbalpha2012_cps2",
    "fbalpha2012-neogeo": "fbalpha2012_neogeo",
    "prboom": "libretro-prboom",
    "nxengine": "nxengine-libretro",
    "gw": "gw-libretro",
}


def head(repo):
    out = subprocess.run(["git", "ls-remote", "https://github.com/libretro/%s.git" % repo, "HEAD"],
                         capture_output=True, text=True, check=True).stdout
    return out.split()[0]


def core_defs(repo, sha):
    url = "https://raw.githubusercontent.com/libretro/%s/%s/.gitlab-ci.yml" % (repo, sha)
    y = urllib.request.urlopen(url).read().decode()
    m = re.search(r"^\.core-defs:\s*\n((?:[ \t].*\n|\s*\n)*)", y, re.M)
    block = m.group(1) if m else ""
    v = dict(re.findall(r"^\s+(CORENAME|MAKEFILE|MAKEFILE_PATH):\s*(\S+)", block, re.M))
    return v.get("CORENAME"), v.get("MAKEFILE", "Makefile"), v.get("MAKEFILE_PATH", ".")


MK = """################################################################################
#
# libretro-{name}
#
################################################################################

LIBRETRO_{VAR}_VERSION = {sha}
LIBRETRO_{VAR}_SITE = https://github.com/libretro/{repo}.git
LIBRETRO_{VAR}_SITE_METHOD = git
LIBRETRO_{VAR}_GIT_SUBMODULES = YES
LIBRETRO_{VAR}_LICENSE = see upstream
LIBRETRO_{VAR}_DEPENDENCIES = libretro-core-info

define LIBRETRO_{VAR}_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/{path} -f {makefile} platform=gcw0 \\
		CC="$(TARGET_CC)" CXX="$(TARGET_CXX)" AR="$(TARGET_AR)"
endef

define LIBRETRO_{VAR}_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/{path}/{core}_libretro.so \\
		$(TARGET_DIR)/usr/lib/libretro/{core}_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/{core}_libretro.so
endef

$(eval $(generic-package))
"""

CFG = """config BR2_PACKAGE_LIBRETRO_{VAR}
	bool "libretro-{name}"
	depends on BR2_INSTALL_LIBSTDCPP
	select BR2_PACKAGE_LIBRETRO_CORE_INFO
	help
	  {core} libretro core (https://github.com/libretro/{repo}).
"""


def main():
    menu = []
    for name, repo in CORES.items():
        sha = head(repo)
        core, mk, path = core_defs(repo, sha)
        if not core:
            raise SystemExit("%s: no CORENAME in .gitlab-ci.yml" % repo)
        var = name.upper().replace("-", "_")
        d = os.path.join(PKG, "libretro-" + name)
        os.makedirs(d, exist_ok=True)
        args = dict(name=name, VAR=var, sha=sha, repo=repo, core=core, makefile=mk,
                    path=path.rstrip("/") or ".")
        open(os.path.join(d, "libretro-%s.mk" % name), "w").write(MK.format(**args))
        open(os.path.join(d, "Config.in"), "w").write(CFG.format(**args))
        menu.append(name)
        print("%-20s %s %s -f %s (%s)" % (name, sha[:10], path, mk, core))
    with open(os.path.join(PKG, "Config.in.cores"), "w") as f:
        f.write('menu "libretro cores"\n')
        f.write('\tsource "$BR2_EXTERNAL_OPENDINGUX_HC_PATH/package/libretro-core-info/Config.in"\n')
        for n in menu:
            f.write('\tsource "$BR2_EXTERNAL_OPENDINGUX_HC_PATH/package/libretro-%s/Config.in"\n' % n)
        f.write("endmenu\n")
    with open(os.path.join(HERE, "cores.fragment"), "w") as f:  # lines for opendingux_hc_defconfig
        for n in menu:
            f.write("BR2_PACKAGE_LIBRETRO_%s=y\n" % n.upper().replace("-", "_"))


if __name__ == "__main__":
    main()
