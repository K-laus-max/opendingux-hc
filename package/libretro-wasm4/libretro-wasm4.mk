################################################################################
#
# libretro-wasm4
#
################################################################################

LIBRETRO_WASM4_VERSION = 9d6c962785cfe3719d0245fd279ecbe98a4dbb63
LIBRETRO_WASM4_SITE = https://git.libretro.com/libretro/wasm4.git
LIBRETRO_WASM4_SITE_METHOD = git
LIBRETRO_WASM4_GIT_SUBMODULES = YES
LIBRETRO_WASM4_LICENSE = see upstream
LIBRETRO_WASM4_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_WASM4_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) runtimes/native -Bbuild-odhc -DCMAKE_BUILD_TYPE=Release -DLIBRETRO=ON \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target wasm4_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_WASM4_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/runtimes/native -name wasm4_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/wasm4_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/wasm4_libretro.so
endef

$(eval $(generic-package))
