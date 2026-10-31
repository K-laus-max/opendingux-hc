################################################################################
#
# libretro-fuse
#
################################################################################

LIBRETRO_FUSE_VERSION = e997e2bc32c888348f862f69f2c53babfedf7791
LIBRETRO_FUSE_SITE = https://github.com/libretro/fuse-libretro.git
LIBRETRO_FUSE_SITE_METHOD = git
LIBRETRO_FUSE_GIT_SUBMODULES = YES
LIBRETRO_FUSE_LICENSE = see upstream
LIBRETRO_FUSE_DEPENDENCIES = libretro-core-info

define LIBRETRO_FUSE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_FUSE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./fuse_libretro.so $(@D)/fuse_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/fuse_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/fuse_libretro.so
endef

$(eval $(generic-package))
