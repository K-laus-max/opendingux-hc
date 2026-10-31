################################################################################
#
# libretro-gearboy
#
################################################################################

LIBRETRO_GEARBOY_VERSION = 997da465e1c89e8bcceddb6bf5812d8c6724392d
LIBRETRO_GEARBOY_SITE = https://github.com/drhelius/Gearboy.git
LIBRETRO_GEARBOY_SITE_METHOD = git
LIBRETRO_GEARBOY_GIT_SUBMODULES = YES
LIBRETRO_GEARBOY_LICENSE = see upstream
LIBRETRO_GEARBOY_DEPENDENCIES = libretro-core-info

define LIBRETRO_GEARBOY_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platforms/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GEARBOY_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platforms/libretro/gearboy_libretro.so $(@D)/gearboy_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gearboy_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gearboy_libretro.so
endef

$(eval $(generic-package))
