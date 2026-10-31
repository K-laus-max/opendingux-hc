################################################################################
#
# libretro-pd777
#
################################################################################

LIBRETRO_PD777_VERSION = 13910d1cf8b139b7560fc61f7a2e0f6c95e407e5
LIBRETRO_PD777_SITE = https://git.libretro.com/libretro/pd777.git
LIBRETRO_PD777_SITE_METHOD = git
LIBRETRO_PD777_GIT_SUBMODULES = YES
LIBRETRO_PD777_LICENSE = see upstream
LIBRETRO_PD777_DEPENDENCIES = libretro-core-info

define LIBRETRO_PD777_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/source/libretro -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_PD777_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/source/libretro/pd777_libretro.so $(@D)/pd777_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/pd777_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/pd777_libretro.so
endef

$(eval $(generic-package))
