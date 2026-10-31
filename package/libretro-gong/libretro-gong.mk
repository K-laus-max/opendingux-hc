################################################################################
#
# libretro-gong
#
################################################################################

LIBRETRO_GONG_VERSION = 69ef0b69dc542af4c1cf2efcc451dd6c378281b6
LIBRETRO_GONG_SITE = https://github.com/libretro/gong.git
LIBRETRO_GONG_SITE_METHOD = git
LIBRETRO_GONG_GIT_SUBMODULES = YES
LIBRETRO_GONG_LICENSE = see upstream
LIBRETRO_GONG_DEPENDENCIES = libretro-core-info

define LIBRETRO_GONG_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GONG_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./gong_libretro.so $(@D)/gong_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gong_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gong_libretro.so
endef

$(eval $(generic-package))
