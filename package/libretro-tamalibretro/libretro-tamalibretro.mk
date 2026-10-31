################################################################################
#
# libretro-tamalibretro
#
################################################################################

LIBRETRO_TAMALIBRETRO_VERSION = ea8dd612eaab375a04f976149dc693cb5d208b27
LIBRETRO_TAMALIBRETRO_SITE = https://github.com/celerizer/tamalibretro.git
LIBRETRO_TAMALIBRETRO_SITE_METHOD = git
LIBRETRO_TAMALIBRETRO_GIT_SUBMODULES = YES
LIBRETRO_TAMALIBRETRO_LICENSE = see upstream
LIBRETRO_TAMALIBRETRO_DEPENDENCIES = libretro-core-info

define LIBRETRO_TAMALIBRETRO_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_TAMALIBRETRO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./tamalibretro_libretro.so $(@D)/tamalibretro_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/tamalibretro_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/tamalibretro_libretro.so
endef

$(eval $(generic-package))
