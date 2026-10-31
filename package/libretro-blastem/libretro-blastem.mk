################################################################################
#
# libretro-blastem
#
################################################################################

LIBRETRO_BLASTEM_VERSION = 2230addc4dd74dd094fd264987fd808abba32d0e
LIBRETRO_BLASTEM_SITE = https://github.com/libretro/blastem.git
LIBRETRO_BLASTEM_SITE_METHOD = git
LIBRETRO_BLASTEM_GIT_SUBMODULES = YES
LIBRETRO_BLASTEM_LICENSE = see upstream
LIBRETRO_BLASTEM_DEPENDENCIES = libretro-core-info

define LIBRETRO_BLASTEM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_BLASTEM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./blastem_libretro.so $(@D)/blastem_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/blastem_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/blastem_libretro.so
endef

$(eval $(generic-package))
