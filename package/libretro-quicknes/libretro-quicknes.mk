################################################################################
#
# libretro-quicknes
#
################################################################################

LIBRETRO_QUICKNES_VERSION = 26bb785c9deddb66a17717b21bb4e328f03ade32
LIBRETRO_QUICKNES_SITE = https://github.com/libretro/QuickNES_Core.git
LIBRETRO_QUICKNES_SITE_METHOD = git
LIBRETRO_QUICKNES_GIT_SUBMODULES = YES
LIBRETRO_QUICKNES_LICENSE = see upstream
LIBRETRO_QUICKNES_DEPENDENCIES = libretro-core-info

define LIBRETRO_QUICKNES_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_QUICKNES_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./quicknes_libretro.so $(@D)/quicknes_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/quicknes_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/quicknes_libretro.so
endef

$(eval $(generic-package))
