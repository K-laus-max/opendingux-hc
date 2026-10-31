################################################################################
#
# libretro-xrick
#
################################################################################

LIBRETRO_XRICK_VERSION = fcfde3623a04b4e986548e06d46630fcd0bd1e18
LIBRETRO_XRICK_SITE = https://github.com/libretro/xrick-libretro.git
LIBRETRO_XRICK_SITE_METHOD = git
LIBRETRO_XRICK_GIT_SUBMODULES = YES
LIBRETRO_XRICK_LICENSE = see upstream
LIBRETRO_XRICK_DEPENDENCIES = libretro-core-info

define LIBRETRO_XRICK_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_XRICK_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./xrick_libretro.so $(@D)/xrick_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/xrick_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/xrick_libretro.so
endef

$(eval $(generic-package))
