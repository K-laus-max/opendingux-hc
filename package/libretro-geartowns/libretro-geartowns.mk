################################################################################
#
# libretro-geartowns
#
################################################################################

LIBRETRO_GEARTOWNS_VERSION = c091ff39181c9553d4cf63ffed4fae0da0409553
LIBRETRO_GEARTOWNS_SITE = https://github.com/drhelius/Geartowns.git
LIBRETRO_GEARTOWNS_SITE_METHOD = git
LIBRETRO_GEARTOWNS_GIT_SUBMODULES = YES
LIBRETRO_GEARTOWNS_LICENSE = see upstream
LIBRETRO_GEARTOWNS_DEPENDENCIES = libretro-core-info

define LIBRETRO_GEARTOWNS_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platforms/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GEARTOWNS_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platforms/libretro/geartowns_libretro.so $(@D)/geartowns_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/geartowns_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/geartowns_libretro.so
endef

$(eval $(generic-package))
