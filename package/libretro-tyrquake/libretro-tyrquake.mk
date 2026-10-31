################################################################################
#
# libretro-tyrquake
#
################################################################################

LIBRETRO_TYRQUAKE_VERSION = 67db338ff4d27fdbcead61d4e54938d758ae62cb
LIBRETRO_TYRQUAKE_SITE = https://github.com/libretro/tyrquake.git
LIBRETRO_TYRQUAKE_SITE_METHOD = git
LIBRETRO_TYRQUAKE_GIT_SUBMODULES = YES
LIBRETRO_TYRQUAKE_LICENSE = see upstream
LIBRETRO_TYRQUAKE_DEPENDENCIES = libretro-core-info

define LIBRETRO_TYRQUAKE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_TYRQUAKE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./tyrquake_libretro.so $(@D)/tyrquake_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/tyrquake_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/tyrquake_libretro.so
endef

$(eval $(generic-package))
