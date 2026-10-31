################################################################################
#
# libretro-gw
#
################################################################################

LIBRETRO_GW_VERSION = 91d599b951e7bfe7e040347f58667cba20074adc
LIBRETRO_GW_SITE = https://github.com/libretro/gw-libretro.git
LIBRETRO_GW_SITE_METHOD = git
LIBRETRO_GW_GIT_SUBMODULES = YES
LIBRETRO_GW_LICENSE = see upstream
LIBRETRO_GW_DEPENDENCIES = libretro-core-info

define LIBRETRO_GW_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GW_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./gw_libretro.so $(@D)/gw_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gw_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gw_libretro.so
endef

$(eval $(generic-package))
