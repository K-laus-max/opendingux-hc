################################################################################
#
# libretro-nxengine
#
################################################################################

LIBRETRO_NXENGINE_VERSION = fd1c0686f8b4c0aea9b5addbc077e3ad7da23bb7
LIBRETRO_NXENGINE_SITE = https://github.com/libretro/nxengine-libretro.git
LIBRETRO_NXENGINE_SITE_METHOD = git
LIBRETRO_NXENGINE_GIT_SUBMODULES = YES
LIBRETRO_NXENGINE_LICENSE = see upstream
LIBRETRO_NXENGINE_DEPENDENCIES = libretro-core-info

define LIBRETRO_NXENGINE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_NXENGINE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./nxengine_libretro.so $(@D)/nxengine_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/nxengine_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/nxengine_libretro.so
endef

$(eval $(generic-package))
