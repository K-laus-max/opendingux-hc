################################################################################
#
# retroarch-dingux
#
################################################################################

RETROARCH_DINGUX_VERSION = v1.22.2
RETROARCH_DINGUX_SITE = $(call github,libretro,RetroArch,$(RETROARCH_DINGUX_VERSION))
RETROARCH_DINGUX_LICENSE = GPL-3.0+
RETROARCH_DINGUX_LICENSE_FILES = COPYING
RETROARCH_DINGUX_DEPENDENCIES = sdl alsa-lib udev libshake openssl zlib freetype

RETROARCH_DINGUX_MAKE_OPTS = \
	TOOLCHAIN_DIR=$(HOST_DIR) \
	GCW0_CC="$(TARGET_CC)" \
	GCW0_CXX="$(TARGET_CXX)" \
	GCW0_STRIP="$(TARGET_STRIP)" \
	GCW0_SDL_CONFIG=$(STAGING_DIR)/usr/bin/sdl-config \
	GCW0_FREETYPE_CONFIG=$(STAGING_DIR)/usr/bin/freetype-config \
	GCW0_INC_DIR=$(STAGING_DIR)/usr/include \
	GCW0_LIB_DIR=$(STAGING_DIR)/usr/lib

define RETROARCH_DINGUX_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) -f Makefile.rg350_odbeta \
		$(RETROARCH_DINGUX_MAKE_OPTS) retroarch
endef

define RETROARCH_DINGUX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/retroarch $(TARGET_DIR)/usr/bin/retroarch
	$(INSTALL) -D -m 0644 $(RETROARCH_DINGUX_PKGDIR)/retroarch.cfg \
		$(TARGET_DIR)/usr/share/opendingux-hc/retroarch.cfg
	$(INSTALL) -D -m 0644 $(RETROARCH_DINGUX_PKGDIR)/retroarch.link \
		$(TARGET_DIR)/usr/share/gmenu2x/sections/emulators/retroarch
	mkdir -p $(TARGET_DIR)/usr/lib/libretro
endef

$(eval $(generic-package))
