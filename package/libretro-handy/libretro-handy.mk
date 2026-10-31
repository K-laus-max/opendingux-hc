################################################################################
#
# libretro-handy
#
################################################################################

LIBRETRO_HANDY_VERSION = bc55d462f0b2d6b073ea93dc552ebd73cec60fd1
LIBRETRO_HANDY_SITE = https://github.com/libretro/libretro-handy.git
LIBRETRO_HANDY_SITE_METHOD = git
LIBRETRO_HANDY_GIT_SUBMODULES = YES
LIBRETRO_HANDY_LICENSE = see upstream
LIBRETRO_HANDY_DEPENDENCIES = libretro-core-info

define LIBRETRO_HANDY_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_HANDY_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./handy_libretro.so $(@D)/handy_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/handy_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/handy_libretro.so
endef

$(eval $(generic-package))
