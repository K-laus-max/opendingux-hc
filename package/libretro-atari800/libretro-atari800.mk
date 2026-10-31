################################################################################
#
# libretro-atari800
#
################################################################################

LIBRETRO_ATARI800_VERSION = 4e7fbc73765c1a9670c7506616046ad1d4ccda51
LIBRETRO_ATARI800_SITE = https://github.com/libretro/libretro-atari800.git
LIBRETRO_ATARI800_SITE_METHOD = git
LIBRETRO_ATARI800_GIT_SUBMODULES = YES
LIBRETRO_ATARI800_LICENSE = see upstream
LIBRETRO_ATARI800_DEPENDENCIES = libretro-core-info

define LIBRETRO_ATARI800_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_ATARI800_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./atari800_libretro.so $(@D)/atari800_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/atari800_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/atari800_libretro.so
endef

$(eval $(generic-package))
