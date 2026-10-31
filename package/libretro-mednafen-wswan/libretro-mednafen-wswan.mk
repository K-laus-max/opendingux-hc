################################################################################
#
# libretro-mednafen-wswan
#
################################################################################

LIBRETRO_MEDNAFEN_WSWAN_VERSION = 4b01295838ea89e3f1355bbe4cb5cf98aa6108cd
LIBRETRO_MEDNAFEN_WSWAN_SITE = https://github.com/libretro/beetle-wswan-libretro.git
LIBRETRO_MEDNAFEN_WSWAN_SITE_METHOD = git
LIBRETRO_MEDNAFEN_WSWAN_GIT_SUBMODULES = YES
LIBRETRO_MEDNAFEN_WSWAN_LICENSE = see upstream
LIBRETRO_MEDNAFEN_WSWAN_DEPENDENCIES = libretro-core-info

define LIBRETRO_MEDNAFEN_WSWAN_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MEDNAFEN_WSWAN_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./mednafen_wswan_libretro.so $(@D)/mednafen_wswan_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/mednafen_wswan_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mednafen_wswan_libretro.so
endef

$(eval $(generic-package))
