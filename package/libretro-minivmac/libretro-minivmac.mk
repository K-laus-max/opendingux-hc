################################################################################
#
# libretro-minivmac
#
################################################################################

LIBRETRO_MINIVMAC_VERSION = babdf7b53d361a7225858b68a8a64efe8b06f5e5
LIBRETRO_MINIVMAC_SITE = https://github.com/libretro/libretro-minivmac.git
LIBRETRO_MINIVMAC_SITE_METHOD = git
LIBRETRO_MINIVMAC_GIT_SUBMODULES = YES
LIBRETRO_MINIVMAC_LICENSE = see upstream
LIBRETRO_MINIVMAC_DEPENDENCIES = libretro-core-info

define LIBRETRO_MINIVMAC_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_MINIVMAC_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./minivmac_libretro.so $(@D)/minivmac_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/minivmac_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/minivmac_libretro.so
endef

$(eval $(generic-package))
