################################################################################
#
# libretro-dosbox-pure
#
################################################################################

LIBRETRO_DOSBOX_PURE_VERSION = cdaea10ce8cac231bc341ca05d4c5e4e5fe0fbd5
LIBRETRO_DOSBOX_PURE_SITE = https://git.libretro.com/libretro/dosbox-pure.git
LIBRETRO_DOSBOX_PURE_SITE_METHOD = git
LIBRETRO_DOSBOX_PURE_GIT_SUBMODULES = YES
LIBRETRO_DOSBOX_PURE_LICENSE = see upstream
LIBRETRO_DOSBOX_PURE_DEPENDENCIES = libretro-core-info

define LIBRETRO_DOSBOX_PURE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)" STRIPCMD="$(TARGET_STRIP) --strip-all"
endef

define LIBRETRO_DOSBOX_PURE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./dosbox_pure_libretro.so $(@D)/dosbox_pure_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/dosbox_pure_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/dosbox_pure_libretro.so
endef

$(eval $(generic-package))
