################################################################################
#
# libretro-mame2003
#
################################################################################

LIBRETRO_MAME2003_VERSION = b9ac708f922386a0ae1f2379dbb31b60d7ec7b25
LIBRETRO_MAME2003_SITE = https://github.com/libretro/mame2003-libretro.git
LIBRETRO_MAME2003_SITE_METHOD = git
LIBRETRO_MAME2003_GIT_SUBMODULES = YES
LIBRETRO_MAME2003_LICENSE = see upstream
LIBRETRO_MAME2003_DEPENDENCIES = libretro-core-info

define LIBRETRO_MAME2003_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MAME2003_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./mame2003_libretro.so $(@D)/mame2003_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/mame2003_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mame2003_libretro.so
endef

$(eval $(generic-package))
