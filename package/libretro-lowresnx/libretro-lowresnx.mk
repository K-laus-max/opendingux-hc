################################################################################
#
# libretro-lowresnx
#
################################################################################

LIBRETRO_LOWRESNX_VERSION = 63d5988f74e1eea2ecd6ea0445a8ce260b0a9822
LIBRETRO_LOWRESNX_SITE = https://github.com/timoinutilis/lowres-nx.git
LIBRETRO_LOWRESNX_SITE_METHOD = git
LIBRETRO_LOWRESNX_GIT_SUBMODULES = YES
LIBRETRO_LOWRESNX_LICENSE = see upstream
LIBRETRO_LOWRESNX_DEPENDENCIES = libretro-core-info

define LIBRETRO_LOWRESNX_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/platform/LibRetro -f Makefile platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_LOWRESNX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/platform/LibRetro/lowresnx_libretro.so $(@D)/lowresnx_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/lowresnx_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/lowresnx_libretro.so
endef

$(eval $(generic-package))
