################################################################################
#
# libretro-81
#
################################################################################

LIBRETRO_81_VERSION = fa7094910d040baa5fd8b11dbf6a1a618330ecd9
LIBRETRO_81_SITE = https://github.com/libretro/81-libretro.git
LIBRETRO_81_SITE_METHOD = git
LIBRETRO_81_GIT_SUBMODULES = YES
LIBRETRO_81_LICENSE = see upstream
LIBRETRO_81_DEPENDENCIES = libretro-core-info

define LIBRETRO_81_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_81_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./81_libretro.so $(@D)/81_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/81_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/81_libretro.so
endef

$(eval $(generic-package))
