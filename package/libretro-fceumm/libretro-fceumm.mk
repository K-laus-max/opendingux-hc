################################################################################
#
# libretro-fceumm
#
################################################################################

LIBRETRO_FCEUMM_VERSION = ac0d00a7fc01166f84c7bac01d1084ebfd2b865e
LIBRETRO_FCEUMM_SITE = https://github.com/libretro/libretro-fceumm.git
LIBRETRO_FCEUMM_SITE_METHOD = git
LIBRETRO_FCEUMM_GIT_SUBMODULES = YES
LIBRETRO_FCEUMM_LICENSE = see upstream
LIBRETRO_FCEUMM_DEPENDENCIES = libretro-core-info

define LIBRETRO_FCEUMM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/. -f Makefile.libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" AR="$(TARGET_AR)"
endef

define LIBRETRO_FCEUMM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(firstword $(wildcard $(@D)/./fceumm_libretro.so $(@D)/fceumm_libretro.so)) \
		$(TARGET_DIR)/usr/lib/libretro/fceumm_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/fceumm_libretro.so
endef

$(eval $(generic-package))
