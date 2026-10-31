################################################################################
#
# libretro-gearsystem
#
################################################################################

LIBRETRO_GEARSYSTEM_VERSION = d18766b353eb187b11f2ddef29d5010b9d114dcd
LIBRETRO_GEARSYSTEM_SITE = https://github.com/drhelius/Gearsystem.git
LIBRETRO_GEARSYSTEM_SITE_METHOD = git
LIBRETRO_GEARSYSTEM_GIT_SUBMODULES = YES
LIBRETRO_GEARSYSTEM_LICENSE = see upstream
LIBRETRO_GEARSYSTEM_DEPENDENCIES = libretro-core-info

define LIBRETRO_GEARSYSTEM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platforms/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GEARSYSTEM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platforms/libretro/gearsystem_libretro.so $(@D)/gearsystem_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gearsystem_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gearsystem_libretro.so
endef

$(eval $(generic-package))
