################################################################################
#
# libretro-uw8
#
################################################################################

LIBRETRO_UW8_VERSION = 1a64f4bde9662cb3dc04214d2b9f8ead19c85f0a
LIBRETRO_UW8_SITE = https://github.com/libretro/uw8-libretro.git
LIBRETRO_UW8_SITE_METHOD = git
LIBRETRO_UW8_GIT_SUBMODULES = YES
LIBRETRO_UW8_LICENSE = see upstream
LIBRETRO_UW8_DEPENDENCIES = libretro-core-info

define LIBRETRO_UW8_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_UW8_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./uw8_libretro.so $(@D)/uw8_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/uw8_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/uw8_libretro.so
endef

$(eval $(generic-package))
