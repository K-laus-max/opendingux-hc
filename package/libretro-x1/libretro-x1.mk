################################################################################
#
# libretro-x1
#
################################################################################

LIBRETRO_X1_VERSION = 3106aa54ffb244cca4019a6e95dacaa698781bc3
LIBRETRO_X1_SITE = https://github.com/libretro/xmil-libretro.git
LIBRETRO_X1_SITE_METHOD = git
LIBRETRO_X1_GIT_SUBMODULES = YES
LIBRETRO_X1_LICENSE = see upstream
LIBRETRO_X1_DEPENDENCIES = libretro-core-info

define LIBRETRO_X1_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/libretro -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_X1_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/libretro/x1_libretro.so $(@D)/x1_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/x1_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/x1_libretro.so
endef

$(eval $(generic-package))
