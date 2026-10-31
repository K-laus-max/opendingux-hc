################################################################################
#
# libretro-jaxe
#
################################################################################

LIBRETRO_JAXE_VERSION = c767afd785e01a15bcd575a2d93b737add82b675
LIBRETRO_JAXE_SITE = https://github.com/kurtjd/jaxe.git
LIBRETRO_JAXE_SITE_METHOD = git
LIBRETRO_JAXE_GIT_SUBMODULES = YES
LIBRETRO_JAXE_LICENSE = see upstream
LIBRETRO_JAXE_DEPENDENCIES = libretro-core-info

define LIBRETRO_JAXE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_JAXE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./jaxe_libretro.so $(@D)/jaxe_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/jaxe_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/jaxe_libretro.so
endef

$(eval $(generic-package))
