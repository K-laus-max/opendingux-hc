################################################################################
#
# libretro-quasi88
#
################################################################################

LIBRETRO_QUASI88_VERSION = 7884be5277776a5d8c4fdc4e574e9b5b589945c9
LIBRETRO_QUASI88_SITE = https://github.com/libretro/quasi88-libretro.git
LIBRETRO_QUASI88_SITE_METHOD = git
LIBRETRO_QUASI88_GIT_SUBMODULES = YES
LIBRETRO_QUASI88_LICENSE = see upstream
LIBRETRO_QUASI88_DEPENDENCIES = libretro-core-info

define LIBRETRO_QUASI88_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_QUASI88_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./quasi88_libretro.so $(@D)/quasi88_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/quasi88_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/quasi88_libretro.so
endef

$(eval $(generic-package))
