################################################################################
#
# libretro-snes9x2005
#
################################################################################

LIBRETRO_SNES9X2005_VERSION = a79dfe9047e7fec58808aefe48ad2bf499c7af11
LIBRETRO_SNES9X2005_SITE = https://github.com/libretro/snes9x2005.git
LIBRETRO_SNES9X2005_SITE_METHOD = git
LIBRETRO_SNES9X2005_GIT_SUBMODULES = YES
LIBRETRO_SNES9X2005_LICENSE = see upstream
LIBRETRO_SNES9X2005_DEPENDENCIES = libretro-core-info

define LIBRETRO_SNES9X2005_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_SNES9X2005_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./snes9x2005_libretro.so $(@D)/snes9x2005_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/snes9x2005_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/snes9x2005_libretro.so
endef

$(eval $(generic-package))
