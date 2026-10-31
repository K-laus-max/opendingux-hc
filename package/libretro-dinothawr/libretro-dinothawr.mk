################################################################################
#
# libretro-dinothawr
#
################################################################################

LIBRETRO_DINOTHAWR_VERSION = 62d3e1ecf85f0feea01cad6809a80303a87e8a28
LIBRETRO_DINOTHAWR_SITE = https://github.com/libretro/Dinothawr.git
LIBRETRO_DINOTHAWR_SITE_METHOD = git
LIBRETRO_DINOTHAWR_GIT_SUBMODULES = YES
LIBRETRO_DINOTHAWR_LICENSE = see upstream
LIBRETRO_DINOTHAWR_DEPENDENCIES = libretro-core-info

define LIBRETRO_DINOTHAWR_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_DINOTHAWR_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./dinothawr_libretro.so $(@D)/dinothawr_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/dinothawr_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/dinothawr_libretro.so
endef

$(eval $(generic-package))
