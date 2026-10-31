################################################################################
#
# libretro-gam4980
#
################################################################################

LIBRETRO_GAM4980_VERSION = 32c531d3e7159081afd8dee72e8266153821095d
LIBRETRO_GAM4980_SITE = https://git.libretro.com/libretro/gam4980.git
LIBRETRO_GAM4980_SITE_METHOD = git
LIBRETRO_GAM4980_GIT_SUBMODULES = YES
LIBRETRO_GAM4980_LICENSE = see upstream
LIBRETRO_GAM4980_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_GAM4980_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc -DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target gam4980_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_GAM4980_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name gam4980_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/gam4980_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/gam4980_libretro.so
endef

$(eval $(generic-package))
