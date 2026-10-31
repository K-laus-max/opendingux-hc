################################################################################
#
# libretro-geargrafx
#
################################################################################

LIBRETRO_GEARGRAFX_VERSION = d037456b88dbea04521c70d60357d614a31d8781
LIBRETRO_GEARGRAFX_SITE = https://github.com/drhelius/Geargrafx.git
LIBRETRO_GEARGRAFX_SITE_METHOD = git
LIBRETRO_GEARGRAFX_GIT_SUBMODULES = YES
LIBRETRO_GEARGRAFX_LICENSE = see upstream
LIBRETRO_GEARGRAFX_DEPENDENCIES = libretro-core-info

define LIBRETRO_GEARGRAFX_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platforms/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GEARGRAFX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platforms/libretro/geargrafx_libretro.so $(@D)/geargrafx_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/geargrafx_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/geargrafx_libretro.so
endef

$(eval $(generic-package))
