################################################################################
#
# libretro-freechaf
#
################################################################################

LIBRETRO_FREECHAF_VERSION = 76c7a84f1f7e80f3e6f2bba96fe100cb24e99124
LIBRETRO_FREECHAF_SITE = https://github.com/libretro/FreeChaF.git
LIBRETRO_FREECHAF_SITE_METHOD = git
LIBRETRO_FREECHAF_GIT_SUBMODULES = YES
LIBRETRO_FREECHAF_LICENSE = see upstream
LIBRETRO_FREECHAF_DEPENDENCIES = libretro-core-info

define LIBRETRO_FREECHAF_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_FREECHAF_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./freechaf_libretro.so $(@D)/freechaf_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/freechaf_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/freechaf_libretro.so
endef

$(eval $(generic-package))
