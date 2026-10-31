################################################################################
#
# libretro-fbalpha2012-cps2
#
################################################################################

LIBRETRO_FBALPHA2012_CPS2_VERSION = e3f3ae46f120228b74d41e2b2862f1fbf1d7eb5b
LIBRETRO_FBALPHA2012_CPS2_SITE = https://github.com/libretro/fbalpha2012_cps2.git
LIBRETRO_FBALPHA2012_CPS2_SITE_METHOD = git
LIBRETRO_FBALPHA2012_CPS2_GIT_SUBMODULES = YES
LIBRETRO_FBALPHA2012_CPS2_LICENSE = see upstream
LIBRETRO_FBALPHA2012_CPS2_DEPENDENCIES = libretro-core-info

define LIBRETRO_FBALPHA2012_CPS2_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_FBALPHA2012_CPS2_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./fbalpha2012_cps2_libretro.so $(@D)/fbalpha2012_cps2_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/fbalpha2012_cps2_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/fbalpha2012_cps2_libretro.so
endef

$(eval $(generic-package))
