################################################################################
#
# libretro-pocketcdg
#
################################################################################

LIBRETRO_POCKETCDG_VERSION = c6fc08d942753342686cb9494e1d285a14c1893c
LIBRETRO_POCKETCDG_SITE = https://github.com/libretro/libretro-pocketcdg.git
LIBRETRO_POCKETCDG_SITE_METHOD = git
LIBRETRO_POCKETCDG_GIT_SUBMODULES = YES
LIBRETRO_POCKETCDG_LICENSE = see upstream
LIBRETRO_POCKETCDG_DEPENDENCIES = libretro-core-info

define LIBRETRO_POCKETCDG_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_POCKETCDG_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./pocketcdg_libretro.so $(@D)/pocketcdg_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/pocketcdg_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/pocketcdg_libretro.so
endef

$(eval $(generic-package))
