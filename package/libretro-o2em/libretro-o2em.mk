################################################################################
#
# libretro-o2em
#
################################################################################

LIBRETRO_O2EM_VERSION = 679d6fec04963f6e70a7ec217e3d0ebb1fe472fc
LIBRETRO_O2EM_SITE = https://github.com/libretro/libretro-o2em.git
LIBRETRO_O2EM_SITE_METHOD = git
LIBRETRO_O2EM_GIT_SUBMODULES = YES
LIBRETRO_O2EM_LICENSE = see upstream
LIBRETRO_O2EM_DEPENDENCIES = libretro-core-info

define LIBRETRO_O2EM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_O2EM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./o2em_libretro.so $(@D)/o2em_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/o2em_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/o2em_libretro.so
endef

$(eval $(generic-package))
