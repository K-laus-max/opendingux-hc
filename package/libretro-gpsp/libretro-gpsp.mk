################################################################################
#
# libretro-gpsp
#
################################################################################

LIBRETRO_GPSP_VERSION = 5819380c2ffb0900219d700a382ee68c464ebb99
LIBRETRO_GPSP_SITE = https://github.com/libretro/gpsp.git
LIBRETRO_GPSP_SITE_METHOD = git
LIBRETRO_GPSP_GIT_SUBMODULES = YES
LIBRETRO_GPSP_LICENSE = see upstream
LIBRETRO_GPSP_DEPENDENCIES = libretro-core-info

define LIBRETRO_GPSP_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GPSP_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./gpsp_libretro.so $(@D)/gpsp_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gpsp_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gpsp_libretro.so
endef

$(eval $(generic-package))
