################################################################################
#
# libretro-vitaquake2-xatrix
#
################################################################################

LIBRETRO_VITAQUAKE2_XATRIX_VERSION = 4b333fe18e8816974f04432af01f87654ae16e21
LIBRETRO_VITAQUAKE2_XATRIX_SITE = https://github.com/libretro/vitaquake2.git
LIBRETRO_VITAQUAKE2_XATRIX_SITE_METHOD = git
LIBRETRO_VITAQUAKE2_XATRIX_GIT_SUBMODULES = YES
LIBRETRO_VITAQUAKE2_XATRIX_LICENSE = see upstream
LIBRETRO_VITAQUAKE2_XATRIX_DEPENDENCIES = libretro-core-info

define LIBRETRO_VITAQUAKE2_XATRIX_BUILD_CMDS
	$(TARGET_MAKE_ENV) basegame="xatrix" $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_VITAQUAKE2_XATRIX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./vitaquake2-xatrix_libretro.so $(@D)/vitaquake2-xatrix_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/vitaquake2-xatrix_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/vitaquake2-xatrix_libretro.so
endef

$(eval $(generic-package))
