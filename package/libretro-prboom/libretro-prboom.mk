################################################################################
#
# libretro-prboom
#
################################################################################

LIBRETRO_PRBOOM_VERSION = 4849268e7342494193f2bbf2d0128a751cf58da7
LIBRETRO_PRBOOM_SITE = https://github.com/libretro/libretro-prboom.git
LIBRETRO_PRBOOM_SITE_METHOD = git
LIBRETRO_PRBOOM_GIT_SUBMODULES = YES
LIBRETRO_PRBOOM_LICENSE = see upstream
LIBRETRO_PRBOOM_DEPENDENCIES = libretro-core-info

define LIBRETRO_PRBOOM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_PRBOOM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./prboom_libretro.so $(@D)/prboom_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/prboom_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/prboom_libretro.so
endef

$(eval $(generic-package))
