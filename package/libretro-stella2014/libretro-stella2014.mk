################################################################################
#
# libretro-stella2014
#
################################################################################

LIBRETRO_STELLA2014_VERSION = 7d1361e407e63f29e52892655069e5fb4096e691
LIBRETRO_STELLA2014_SITE = https://github.com/libretro/stella2014-libretro.git
LIBRETRO_STELLA2014_SITE_METHOD = git
LIBRETRO_STELLA2014_GIT_SUBMODULES = YES
LIBRETRO_STELLA2014_LICENSE = see upstream
LIBRETRO_STELLA2014_DEPENDENCIES = libretro-core-info

define LIBRETRO_STELLA2014_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_STELLA2014_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./stella2014_libretro.so $(@D)/stella2014_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/stella2014_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/stella2014_libretro.so
endef

$(eval $(generic-package))
