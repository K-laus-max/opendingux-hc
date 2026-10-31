################################################################################
#
# libretro-mgba
#
################################################################################

LIBRETRO_MGBA_VERSION = 7a12d6d4b9acb14c0ae62c9166b6a2f3d08007f6
LIBRETRO_MGBA_SITE = https://git.libretro.com/libretro/mgba.git
LIBRETRO_MGBA_SITE_METHOD = git
LIBRETRO_MGBA_GIT_SUBMODULES = YES
LIBRETRO_MGBA_LICENSE = see upstream
LIBRETRO_MGBA_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_MGBA_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc -DLIBMGBA_ONLY=ON -DBUILD_LIBRETRO=ON \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target mgba_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_MGBA_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name mgba_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/mgba_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mgba_libretro.so
endef

$(eval $(generic-package))
