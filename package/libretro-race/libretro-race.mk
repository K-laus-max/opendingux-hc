################################################################################
#
# libretro-race
#
################################################################################

LIBRETRO_RACE_VERSION = c7810dd7f172827bfa2004813bc000b13786636b
LIBRETRO_RACE_SITE = https://github.com/libretro/RACE.git
LIBRETRO_RACE_SITE_METHOD = git
LIBRETRO_RACE_GIT_SUBMODULES = YES
LIBRETRO_RACE_LICENSE = see upstream
LIBRETRO_RACE_DEPENDENCIES = libretro-core-info

define LIBRETRO_RACE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_RACE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./race_libretro.so $(@D)/race_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/race_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/race_libretro.so
endef

$(eval $(generic-package))
