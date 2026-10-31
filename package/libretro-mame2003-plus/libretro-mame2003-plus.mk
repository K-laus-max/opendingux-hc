################################################################################
#
# libretro-mame2003-plus
#
################################################################################

LIBRETRO_MAME2003_PLUS_VERSION = df60f6466d678f38bcb978d73983c9c7ed2cba6e
LIBRETRO_MAME2003_PLUS_SITE = https://github.com/libretro/mame2003-plus-libretro.git
LIBRETRO_MAME2003_PLUS_SITE_METHOD = git
LIBRETRO_MAME2003_PLUS_GIT_SUBMODULES = YES
LIBRETRO_MAME2003_PLUS_LICENSE = see upstream
LIBRETRO_MAME2003_PLUS_DEPENDENCIES = libretro-core-info

define LIBRETRO_MAME2003_PLUS_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC)" CXX="$(TARGET_CXX)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MAME2003_PLUS_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/./mame2003_plus_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/mame2003_plus_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mame2003_plus_libretro.so
endef

$(eval $(generic-package))
