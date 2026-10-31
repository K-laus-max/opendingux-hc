################################################################################
#
# libretro-bk
#
################################################################################

LIBRETRO_BK_VERSION = 92042a753289cedf05e7e6bd8e75849f83e48966
LIBRETRO_BK_SITE = https://github.com/libretro/bk-emulator.git
LIBRETRO_BK_SITE_METHOD = git
LIBRETRO_BK_GIT_SUBMODULES = YES
LIBRETRO_BK_LICENSE = see upstream
LIBRETRO_BK_DEPENDENCIES = libretro-core-info

define LIBRETRO_BK_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_BK_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./bk_libretro.so $(@D)/bk_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/bk_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/bk_libretro.so
endef

$(eval $(generic-package))
