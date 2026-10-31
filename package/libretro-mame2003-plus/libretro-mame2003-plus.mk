################################################################################
#
# libretro-mame2003-plus
#
################################################################################

LIBRETRO_MAME2003_PLUS_VERSION = 90149e76d23181228e148794067484a84bf00d54
LIBRETRO_MAME2003_PLUS_SITE = https://github.com/libretro/mame2003-plus-libretro.git
LIBRETRO_MAME2003_PLUS_SITE_METHOD = git
LIBRETRO_MAME2003_PLUS_GIT_SUBMODULES = YES
LIBRETRO_MAME2003_PLUS_LICENSE = see upstream
LIBRETRO_MAME2003_PLUS_DEPENDENCIES = libretro-core-info

define LIBRETRO_MAME2003_PLUS_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MAME2003_PLUS_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./mame2003_plus_libretro.so $(@D)/mame2003_plus_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/mame2003_plus_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mame2003_plus_libretro.so
endef

$(eval $(generic-package))
