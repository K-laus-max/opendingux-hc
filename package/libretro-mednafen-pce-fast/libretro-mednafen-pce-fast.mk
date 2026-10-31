################################################################################
#
# libretro-mednafen-pce-fast
#
################################################################################

LIBRETRO_MEDNAFEN_PCE_FAST_VERSION = 2de1ce1c3f237b161c126c54ba407990bb86d1e9
LIBRETRO_MEDNAFEN_PCE_FAST_SITE = https://github.com/libretro/beetle-pce-fast-libretro.git
LIBRETRO_MEDNAFEN_PCE_FAST_SITE_METHOD = git
LIBRETRO_MEDNAFEN_PCE_FAST_GIT_SUBMODULES = YES
LIBRETRO_MEDNAFEN_PCE_FAST_LICENSE = see upstream
LIBRETRO_MEDNAFEN_PCE_FAST_DEPENDENCIES = libretro-core-info

define LIBRETRO_MEDNAFEN_PCE_FAST_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MEDNAFEN_PCE_FAST_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./mednafen_pce_fast_libretro.so $(@D)/mednafen_pce_fast_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/mednafen_pce_fast_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mednafen_pce_fast_libretro.so
endef

$(eval $(generic-package))
