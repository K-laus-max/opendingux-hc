################################################################################
#
# libretro-vice-xplus4
#
################################################################################

LIBRETRO_VICE_XPLUS4_VERSION = 5ebe7d333ab15be57a9dde5f46c29a5bbd5f44f8
LIBRETRO_VICE_XPLUS4_SITE = https://github.com/libretro/vice-libretro.git
LIBRETRO_VICE_XPLUS4_SITE_METHOD = git
LIBRETRO_VICE_XPLUS4_GIT_SUBMODULES = YES
LIBRETRO_VICE_XPLUS4_LICENSE = see upstream
LIBRETRO_VICE_XPLUS4_DEPENDENCIES = libretro-core-info

define LIBRETRO_VICE_XPLUS4_BUILD_CMDS
	$(TARGET_MAKE_ENV) EMUTYPE="xplus4" $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_VICE_XPLUS4_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./vice_xplus4_libretro.so $(@D)/vice_xplus4_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/vice_xplus4_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/vice_xplus4_libretro.so
endef

$(eval $(generic-package))
