################################################################################
#
# libretro-gearlynx
#
################################################################################

LIBRETRO_GEARLYNX_VERSION = 90e63bcee9f0df43dd352e51ab53f35f519e33d5
LIBRETRO_GEARLYNX_SITE = https://github.com/drhelius/Gearlynx.git
LIBRETRO_GEARLYNX_SITE_METHOD = git
LIBRETRO_GEARLYNX_GIT_SUBMODULES = YES
LIBRETRO_GEARLYNX_LICENSE = see upstream
LIBRETRO_GEARLYNX_DEPENDENCIES = libretro-core-info

define LIBRETRO_GEARLYNX_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platforms/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GEARLYNX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platforms/libretro/gearlynx_libretro.so $(@D)/gearlynx_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gearlynx_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gearlynx_libretro.so
endef

$(eval $(generic-package))
