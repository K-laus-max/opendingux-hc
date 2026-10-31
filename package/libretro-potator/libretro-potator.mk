################################################################################
#
# libretro-potator
#
################################################################################

LIBRETRO_POTATOR_VERSION = 227c5f6f3ce74d32e9002ce24c1420288559a860
LIBRETRO_POTATOR_SITE = https://github.com/libretro/potator.git
LIBRETRO_POTATOR_SITE_METHOD = git
LIBRETRO_POTATOR_GIT_SUBMODULES = YES
LIBRETRO_POTATOR_LICENSE = see upstream
LIBRETRO_POTATOR_DEPENDENCIES = libretro-core-info

define LIBRETRO_POTATOR_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platform/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_POTATOR_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platform/libretro/potator_libretro.so $(@D)/potator_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/potator_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/potator_libretro.so
endef

$(eval $(generic-package))
