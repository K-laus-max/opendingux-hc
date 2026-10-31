################################################################################
#
# libretro-numero
#
################################################################################

LIBRETRO_NUMERO_VERSION = c0b07a39782feafebcde0c8ccfa91fc92732c999
LIBRETRO_NUMERO_SITE = https://github.com/nbarkhina/numero.git
LIBRETRO_NUMERO_SITE_METHOD = git
LIBRETRO_NUMERO_GIT_SUBMODULES = YES
LIBRETRO_NUMERO_LICENSE = see upstream
LIBRETRO_NUMERO_DEPENDENCIES = libretro-core-info

define LIBRETRO_NUMERO_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_NUMERO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./numero_libretro.so $(@D)/numero_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/numero_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/numero_libretro.so
endef

$(eval $(generic-package))
