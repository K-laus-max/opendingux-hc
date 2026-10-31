################################################################################
#
# libretro-vice-xscpu64
#
################################################################################

LIBRETRO_VICE_XSCPU64_VERSION = 5ebe7d333ab15be57a9dde5f46c29a5bbd5f44f8
LIBRETRO_VICE_XSCPU64_SITE = https://github.com/libretro/vice-libretro.git
LIBRETRO_VICE_XSCPU64_SITE_METHOD = git
LIBRETRO_VICE_XSCPU64_GIT_SUBMODULES = YES
LIBRETRO_VICE_XSCPU64_LICENSE = see upstream
LIBRETRO_VICE_XSCPU64_DEPENDENCIES = libretro-core-info

define LIBRETRO_VICE_XSCPU64_BUILD_CMDS
	$(TARGET_MAKE_ENV) EMUTYPE="xscpu64" $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_VICE_XSCPU64_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./vice_xscpu64_libretro.so $(@D)/vice_xscpu64_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/vice_xscpu64_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/vice_xscpu64_libretro.so
endef

$(eval $(generic-package))
