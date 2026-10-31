################################################################################
#
# libretro-pokemini
#
################################################################################

LIBRETRO_POKEMINI_VERSION = 132111b76343559860532a1ccc094f93f1ed5650
LIBRETRO_POKEMINI_SITE = https://github.com/libretro/PokeMini.git
LIBRETRO_POKEMINI_SITE_METHOD = git
LIBRETRO_POKEMINI_GIT_SUBMODULES = YES
LIBRETRO_POKEMINI_LICENSE = see upstream
LIBRETRO_POKEMINI_DEPENDENCIES = libretro-core-info

define LIBRETRO_POKEMINI_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_POKEMINI_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./pokemini_libretro.so $(@D)/pokemini_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/pokemini_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/pokemini_libretro.so
endef

$(eval $(generic-package))
