################################################################################
#
# libretro-gme
#
################################################################################

LIBRETRO_GME_VERSION = 1562f6207a066e9807243c89648d1cb44e411971
LIBRETRO_GME_SITE = https://github.com/libretro/libretro-gme.git
LIBRETRO_GME_SITE_METHOD = git
LIBRETRO_GME_GIT_SUBMODULES = YES
LIBRETRO_GME_LICENSE = see upstream
LIBRETRO_GME_DEPENDENCIES = libretro-core-info

define LIBRETRO_GME_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_GME_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./gme_libretro.so $(@D)/gme_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/gme_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gme_libretro.so
endef

$(eval $(generic-package))
