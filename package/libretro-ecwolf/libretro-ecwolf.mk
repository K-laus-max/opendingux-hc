################################################################################
#
# libretro-ecwolf
#
################################################################################

LIBRETRO_ECWOLF_VERSION = 0cccd9a85d7ffa33fb695691a8a5db246606518c
LIBRETRO_ECWOLF_SITE = https://github.com/libretro/ecwolf.git
LIBRETRO_ECWOLF_SITE_METHOD = git
LIBRETRO_ECWOLF_GIT_SUBMODULES = YES
LIBRETRO_ECWOLF_LICENSE = see upstream
LIBRETRO_ECWOLF_DEPENDENCIES = libretro-core-info

define LIBRETRO_ECWOLF_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/src/libretro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_ECWOLF_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/src/libretro/ecwolf_libretro.so $(@D)/ecwolf_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/ecwolf_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/ecwolf_libretro.so
endef

$(eval $(generic-package))
