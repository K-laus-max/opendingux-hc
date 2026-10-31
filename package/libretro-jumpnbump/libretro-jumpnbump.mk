################################################################################
#
# libretro-jumpnbump
#
################################################################################

LIBRETRO_JUMPNBUMP_VERSION = 2cc840155ce4bf42b2e9e0ef3854b32d534e607e
LIBRETRO_JUMPNBUMP_SITE = https://github.com/libretro/jumpnbump-libretro.git
LIBRETRO_JUMPNBUMP_SITE_METHOD = git
LIBRETRO_JUMPNBUMP_GIT_SUBMODULES = YES
LIBRETRO_JUMPNBUMP_LICENSE = see upstream
LIBRETRO_JUMPNBUMP_DEPENDENCIES = libretro-core-info

define LIBRETRO_JUMPNBUMP_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_JUMPNBUMP_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./jumpnbump_libretro.so $(@D)/jumpnbump_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/jumpnbump_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/jumpnbump_libretro.so
endef

$(eval $(generic-package))
