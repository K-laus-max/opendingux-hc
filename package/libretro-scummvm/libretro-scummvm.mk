################################################################################
#
# libretro-scummvm
#
################################################################################

# The libretro backend is part of upstream ScummVM; it fetches its pinned
# libretro-common/libretro-deps with git at build time.
LIBRETRO_SCUMMVM_VERSION = v2.9.1
LIBRETRO_SCUMMVM_SITE = $(call github,scummvm,scummvm,$(LIBRETRO_SCUMMVM_VERSION))
LIBRETRO_SCUMMVM_LICENSE = GPL-3.0+
LIBRETRO_SCUMMVM_LICENSE_FILES = COPYING
LIBRETRO_SCUMMVM_DEPENDENCIES = libretro-core-info

define LIBRETRO_SCUMMVM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/backends/platform/libretro platform=gcw0 \
		CC="$(TARGET_CC) $(LIBRETRO_CORE_CFLAGS)" CXX="$(TARGET_CXX) $(LIBRETRO_CORE_CFLAGS)" \
		LD="$(TARGET_CXX)" \
		AR="$(TARGET_AR) cru" RANLIB="$(TARGET_RANLIB)" FORCE_OPENGLNONE=1
endef

define LIBRETRO_SCUMMVM_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/backends/platform/libretro/scummvm_libretro.so \
		$(TARGET_DIR)/usr/lib/libretro/scummvm_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/scummvm_libretro.so
endef

$(eval $(generic-package))
