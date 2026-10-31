################################################################################
#
# libretro-fbalpha2012-cps1
#
################################################################################

LIBRETRO_FBALPHA2012_CPS1_VERSION = 5542c1848ef81e92db311193b01dc349bc29d7cc
LIBRETRO_FBALPHA2012_CPS1_SITE = https://github.com/libretro/fbalpha2012_cps1.git
LIBRETRO_FBALPHA2012_CPS1_SITE_METHOD = git
LIBRETRO_FBALPHA2012_CPS1_GIT_SUBMODULES = YES
LIBRETRO_FBALPHA2012_CPS1_LICENSE = see upstream
LIBRETRO_FBALPHA2012_CPS1_DEPENDENCIES = libretro-core-info

define LIBRETRO_FBALPHA2012_CPS1_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_FBALPHA2012_CPS1_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./fbalpha2012_cps1_libretro.so $(@D)/fbalpha2012_cps1_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/fbalpha2012_cps1_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/fbalpha2012_cps1_libretro.so
endef

$(eval $(generic-package))
