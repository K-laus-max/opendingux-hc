################################################################################
#
# libretro-prosystem
#
################################################################################

LIBRETRO_PROSYSTEM_VERSION = 8a88014287c7a01cd568067e5a557d0a2b2a051f
LIBRETRO_PROSYSTEM_SITE = https://github.com/libretro/prosystem-libretro.git
LIBRETRO_PROSYSTEM_SITE_METHOD = git
LIBRETRO_PROSYSTEM_GIT_SUBMODULES = YES
LIBRETRO_PROSYSTEM_LICENSE = see upstream
LIBRETRO_PROSYSTEM_DEPENDENCIES = libretro-core-info

define LIBRETRO_PROSYSTEM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_PROSYSTEM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./prosystem_libretro.so $(@D)/prosystem_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/prosystem_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/prosystem_libretro.so
endef

$(eval $(generic-package))
