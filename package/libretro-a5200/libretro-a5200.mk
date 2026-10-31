################################################################################
#
# libretro-a5200
#
################################################################################

LIBRETRO_A5200_VERSION = 40c6f2f1ad4a3145b328d5baaf010fae6c7e752b
LIBRETRO_A5200_SITE = https://github.com/libretro/a5200.git
LIBRETRO_A5200_SITE_METHOD = git
LIBRETRO_A5200_GIT_SUBMODULES = YES
LIBRETRO_A5200_LICENSE = see upstream
LIBRETRO_A5200_DEPENDENCIES = libretro-core-info

define LIBRETRO_A5200_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_A5200_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./a5200_libretro.so $(@D)/a5200_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/a5200_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/a5200_libretro.so
endef

$(eval $(generic-package))
