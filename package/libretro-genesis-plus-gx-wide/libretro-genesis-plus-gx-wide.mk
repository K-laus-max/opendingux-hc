################################################################################
#
# libretro-genesis-plus-gx-wide
#
################################################################################

LIBRETRO_GENESIS_PLUS_GX_WIDE_VERSION = b7ad005431f5f0b55e559f6d598d1ed2479bf13b
LIBRETRO_GENESIS_PLUS_GX_WIDE_SITE = https://github.com/libretro/Genesis-Plus-GX-Wide.git
LIBRETRO_GENESIS_PLUS_GX_WIDE_SITE_METHOD = git
LIBRETRO_GENESIS_PLUS_GX_WIDE_GIT_SUBMODULES = YES
LIBRETRO_GENESIS_PLUS_GX_WIDE_LICENSE = see upstream
LIBRETRO_GENESIS_PLUS_GX_WIDE_DEPENDENCIES = libretro-core-info

define LIBRETRO_GENESIS_PLUS_GX_WIDE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GENESIS_PLUS_GX_WIDE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./genesis_plus_gx_wide_libretro.so $(@D)/genesis_plus_gx_wide_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/genesis_plus_gx_wide_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/genesis_plus_gx_wide_libretro.so
endef

$(eval $(generic-package))
