################################################################################
#
# libretro-cannonball
#
################################################################################

LIBRETRO_CANNONBALL_VERSION = 0d83575d920ea4c0a280847a19d7802f673e6a68
LIBRETRO_CANNONBALL_SITE = https://github.com/libretro/cannonball.git
LIBRETRO_CANNONBALL_SITE_METHOD = git
LIBRETRO_CANNONBALL_GIT_SUBMODULES = YES
LIBRETRO_CANNONBALL_LICENSE = see upstream
LIBRETRO_CANNONBALL_DEPENDENCIES = libretro-core-info

define LIBRETRO_CANNONBALL_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_CANNONBALL_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./cannonball_libretro.so $(@D)/cannonball_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/cannonball_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/cannonball_libretro.so
endef

$(eval $(generic-package))
