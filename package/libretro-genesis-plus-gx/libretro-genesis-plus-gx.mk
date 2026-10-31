################################################################################
#
# libretro-genesis-plus-gx
#
################################################################################

LIBRETRO_GENESIS_PLUS_GX_VERSION = f27655b592ef43f317272d79883bcaa10d3ac8ad
LIBRETRO_GENESIS_PLUS_GX_SITE = https://github.com/libretro/Genesis-Plus-GX.git
LIBRETRO_GENESIS_PLUS_GX_SITE_METHOD = git
LIBRETRO_GENESIS_PLUS_GX_GIT_SUBMODULES = YES
LIBRETRO_GENESIS_PLUS_GX_LICENSE = see upstream
LIBRETRO_GENESIS_PLUS_GX_DEPENDENCIES = libretro-core-info

define LIBRETRO_GENESIS_PLUS_GX_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GENESIS_PLUS_GX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./genesis_plus_gx_libretro.so $(@D)/genesis_plus_gx_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/genesis_plus_gx_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/genesis_plus_gx_libretro.so
endef

$(eval $(generic-package))
