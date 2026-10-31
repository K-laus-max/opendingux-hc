################################################################################
#
# libretro-chailove
#
################################################################################

LIBRETRO_CHAILOVE_VERSION = 524ef951abbd07464830ee12a3f6f5e2aba9efd3
LIBRETRO_CHAILOVE_SITE = https://github.com/libretro/libretro-chailove.git
LIBRETRO_CHAILOVE_SITE_METHOD = git
LIBRETRO_CHAILOVE_GIT_SUBMODULES = YES
LIBRETRO_CHAILOVE_LICENSE = see upstream
LIBRETRO_CHAILOVE_DEPENDENCIES = libretro-core-info

define LIBRETRO_CHAILOVE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_CHAILOVE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./chailove_libretro.so $(@D)/chailove_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/chailove_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/chailove_libretro.so
endef

$(eval $(generic-package))
