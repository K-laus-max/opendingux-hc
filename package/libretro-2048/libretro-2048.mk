################################################################################
#
# libretro-2048
#
################################################################################

LIBRETRO_2048_VERSION = 39333f7b13dc4daea7c151d9c38d22b961246343
LIBRETRO_2048_SITE = https://github.com/libretro/libretro-2048.git
LIBRETRO_2048_SITE_METHOD = git
LIBRETRO_2048_GIT_SUBMODULES = YES
LIBRETRO_2048_LICENSE = see upstream
LIBRETRO_2048_DEPENDENCIES = libretro-core-info

define LIBRETRO_2048_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_2048_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./2048_libretro.so $(@D)/2048_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/2048_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/2048_libretro.so
endef

$(eval $(generic-package))
