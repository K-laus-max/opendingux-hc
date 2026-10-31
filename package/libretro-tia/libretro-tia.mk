################################################################################
#
# libretro-tia
#
################################################################################

LIBRETRO_TIA_VERSION = 6ae5bf998fe7a7842294089db17fc86fd73db1f0
LIBRETRO_TIA_SITE = https://git.libretro.com/libretro/tia.git
LIBRETRO_TIA_SITE_METHOD = git
LIBRETRO_TIA_GIT_SUBMODULES = YES
LIBRETRO_TIA_LICENSE = see upstream
LIBRETRO_TIA_DEPENDENCIES = libretro-core-info

define LIBRETRO_TIA_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_TIA_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./tia_libretro.so $(@D)/tia_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/tia_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/tia_libretro.so
endef

$(eval $(generic-package))
