################################################################################
#
# libretro-gearcoleco
#
################################################################################

LIBRETRO_GEARCOLECO_VERSION = 3f2c7fd3df5523ad4fd68d18b2c2130b24288ab2
LIBRETRO_GEARCOLECO_SITE = https://github.com/drhelius/Gearcoleco.git
LIBRETRO_GEARCOLECO_SITE_METHOD = git
LIBRETRO_GEARCOLECO_GIT_SUBMODULES = YES
LIBRETRO_GEARCOLECO_LICENSE = see upstream
LIBRETRO_GEARCOLECO_DEPENDENCIES = libretro-core-info

define LIBRETRO_GEARCOLECO_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platforms/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GEARCOLECO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platforms/libretro/gearcoleco_libretro.so $(@D)/gearcoleco_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gearcoleco_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gearcoleco_libretro.so
endef

$(eval $(generic-package))
