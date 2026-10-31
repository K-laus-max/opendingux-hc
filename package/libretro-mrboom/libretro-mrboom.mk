################################################################################
#
# libretro-mrboom
#
################################################################################

LIBRETRO_MRBOOM_VERSION = 40ac32020b540c4bb418c7d798a990932a65da04
LIBRETRO_MRBOOM_SITE = https://github.com/libretro/mrboom-libretro.git
LIBRETRO_MRBOOM_SITE_METHOD = git
LIBRETRO_MRBOOM_GIT_SUBMODULES = YES
LIBRETRO_MRBOOM_LICENSE = see upstream
LIBRETRO_MRBOOM_DEPENDENCIES = libretro-core-info

define LIBRETRO_MRBOOM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MRBOOM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./mrboom_libretro.so $(@D)/mrboom_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/mrboom_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mrboom_libretro.so
endef

$(eval $(generic-package))
