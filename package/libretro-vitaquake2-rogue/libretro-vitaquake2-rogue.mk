################################################################################
#
# libretro-vitaquake2-rogue
#
################################################################################

LIBRETRO_VITAQUAKE2_ROGUE_VERSION = 4b333fe18e8816974f04432af01f87654ae16e21
LIBRETRO_VITAQUAKE2_ROGUE_SITE = https://github.com/libretro/vitaquake2.git
LIBRETRO_VITAQUAKE2_ROGUE_SITE_METHOD = git
LIBRETRO_VITAQUAKE2_ROGUE_GIT_SUBMODULES = YES
LIBRETRO_VITAQUAKE2_ROGUE_LICENSE = see upstream
LIBRETRO_VITAQUAKE2_ROGUE_DEPENDENCIES = libretro-core-info

define LIBRETRO_VITAQUAKE2_ROGUE_BUILD_CMDS
	$(TARGET_MAKE_ENV) basegame="rogue" $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_VITAQUAKE2_ROGUE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./vitaquake2-rogue_libretro.so $(@D)/vitaquake2-rogue_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/vitaquake2-rogue_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/vitaquake2-rogue_libretro.so
endef

$(eval $(generic-package))
