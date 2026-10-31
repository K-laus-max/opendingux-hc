################################################################################
#
# libretro-vitaquake2-zaero
#
################################################################################

LIBRETRO_VITAQUAKE2_ZAERO_VERSION = 4b333fe18e8816974f04432af01f87654ae16e21
LIBRETRO_VITAQUAKE2_ZAERO_SITE = https://github.com/libretro/vitaquake2.git
LIBRETRO_VITAQUAKE2_ZAERO_SITE_METHOD = git
LIBRETRO_VITAQUAKE2_ZAERO_GIT_SUBMODULES = YES
LIBRETRO_VITAQUAKE2_ZAERO_LICENSE = see upstream
LIBRETRO_VITAQUAKE2_ZAERO_DEPENDENCIES = libretro-core-info

define LIBRETRO_VITAQUAKE2_ZAERO_BUILD_CMDS
	$(TARGET_MAKE_ENV) basegame="zaero" $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_VITAQUAKE2_ZAERO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./vitaquake2-zaero_libretro.so $(@D)/vitaquake2-zaero_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/vitaquake2-zaero_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/vitaquake2-zaero_libretro.so
endef

$(eval $(generic-package))
