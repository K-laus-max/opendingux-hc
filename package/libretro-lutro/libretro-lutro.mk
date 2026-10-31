################################################################################
#
# libretro-lutro
#
################################################################################

LIBRETRO_LUTRO_VERSION = 6224157a615b18507bc0b117a3398c7a324cd3e5
LIBRETRO_LUTRO_SITE = https://github.com/libretro/libretro-lutro.git
LIBRETRO_LUTRO_SITE_METHOD = git
LIBRETRO_LUTRO_GIT_SUBMODULES = YES
LIBRETRO_LUTRO_LICENSE = see upstream
LIBRETRO_LUTRO_DEPENDENCIES = libretro-core-info

define LIBRETRO_LUTRO_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)" AR="$(TARGET_AR) rcu" RANLIB="$(TARGET_RANLIB)"
endef

define LIBRETRO_LUTRO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./lutro_libretro.so $(@D)/lutro_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/lutro_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/lutro_libretro.so
endef

$(eval $(generic-package))
