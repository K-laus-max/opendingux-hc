################################################################################
#
# libretro-retro8
#
################################################################################

LIBRETRO_RETRO8_VERSION = ddc06a142398ee9755894b3f0bb17c8dc428151d
LIBRETRO_RETRO8_SITE = https://github.com/libretro/retro8.git
LIBRETRO_RETRO8_SITE_METHOD = git
LIBRETRO_RETRO8_GIT_SUBMODULES = YES
LIBRETRO_RETRO8_LICENSE = see upstream
LIBRETRO_RETRO8_DEPENDENCIES = libretro-core-info

define LIBRETRO_RETRO8_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_RETRO8_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./retro8_libretro.so $(@D)/retro8_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/retro8_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/retro8_libretro.so
endef

$(eval $(generic-package))
