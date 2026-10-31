################################################################################
#
# libretro-vaporspec
#
################################################################################

LIBRETRO_VAPORSPEC_VERSION = 11f63848a592644722ea1240b4b96785db9b009f
LIBRETRO_VAPORSPEC_SITE = https://git.libretro.com/libretro/vaporspec.git
LIBRETRO_VAPORSPEC_SITE_METHOD = git
LIBRETRO_VAPORSPEC_GIT_SUBMODULES = YES
LIBRETRO_VAPORSPEC_LICENSE = see upstream
LIBRETRO_VAPORSPEC_DEPENDENCIES = libretro-core-info

define LIBRETRO_VAPORSPEC_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/machine -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_VAPORSPEC_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/machine/vaporspec_libretro.so $(@D)/vaporspec_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/vaporspec_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/vaporspec_libretro.so
endef

$(eval $(generic-package))
