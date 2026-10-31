################################################################################
#
# libretro-fbalpha2012-neogeo
#
################################################################################

LIBRETRO_FBALPHA2012_NEOGEO_VERSION = e092097037d494c50d17c5144a2758d68538061b
LIBRETRO_FBALPHA2012_NEOGEO_SITE = https://github.com/libretro/fbalpha2012_neogeo.git
LIBRETRO_FBALPHA2012_NEOGEO_SITE_METHOD = git
LIBRETRO_FBALPHA2012_NEOGEO_GIT_SUBMODULES = YES
LIBRETRO_FBALPHA2012_NEOGEO_LICENSE = see upstream
LIBRETRO_FBALPHA2012_NEOGEO_DEPENDENCIES = libretro-core-info

define LIBRETRO_FBALPHA2012_NEOGEO_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_FBALPHA2012_NEOGEO_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./fbalpha2012_neogeo_libretro.so $(@D)/fbalpha2012_neogeo_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/fbalpha2012_neogeo_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/fbalpha2012_neogeo_libretro.so
endef

$(eval $(generic-package))
