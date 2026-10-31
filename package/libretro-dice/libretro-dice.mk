################################################################################
#
# libretro-dice
#
################################################################################

LIBRETRO_DICE_VERSION = b557d861eb9502799b865a98d794fb81da10ba17
LIBRETRO_DICE_SITE = https://github.com/mittonk/dice-libretro.git
LIBRETRO_DICE_SITE_METHOD = git
LIBRETRO_DICE_GIT_SUBMODULES = YES
LIBRETRO_DICE_LICENSE = see upstream
LIBRETRO_DICE_DEPENDENCIES = libretro-core-info

define LIBRETRO_DICE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_DICE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./dice_libretro.so $(@D)/dice_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/dice_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/dice_libretro.so
endef

$(eval $(generic-package))
