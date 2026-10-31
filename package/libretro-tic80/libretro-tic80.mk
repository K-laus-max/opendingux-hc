################################################################################
#
# libretro-tic80
#
################################################################################

LIBRETRO_TIC80_VERSION = 14fd99edc29962778bc88d81773288ffc6e8aa53
LIBRETRO_TIC80_SITE = https://github.com/nesbox/TIC-80.git
LIBRETRO_TIC80_SITE_METHOD = git
LIBRETRO_TIC80_GIT_SUBMODULES = YES
LIBRETRO_TIC80_LICENSE = see upstream
LIBRETRO_TIC80_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)
define LIBRETRO_TIC80_FENV_GUARD
	$(SED) 's|#include <fenv.h>|#if __has_include(<fenv.h>)\n#include <fenv.h>\n#endif|' \
		$(@D)/core/vendor/quickjs/quickjs.c
endef
LIBRETRO_TIC80_POST_PATCH_HOOKS += LIBRETRO_TIC80_FENV_GUARD

define LIBRETRO_TIC80_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) core -Bbuild-odhc -DBUILD_LIBRETRO=ON -D__LIBRETRO__=ON -DBUILD_PLAYER=OFF -DBUILD_PRO=OFF -DBUILD_SDL=OFF -DBUILD_TOOLS=OFF -DBUILD_TOUCH_INPUT=OFF -DBUILD_STATIC=ON -DBUILD_WITH_ALL=OFF -DBUILD_WITH_LUA=ON -DBUILD_WITH_MOON=ON -DBUILD_WITH_FENNEL=ON -DBUILD_WITH_WREN=ON -DBUILD_WITH_WASM=ON -DBUILD_WITH_SQUIRREL=ON -DBUILD_WITH_PYTHON=ON -DBUILD_WITH_JS=ON -DBUILD_WITH_JANET=ON -DBUILD_WITH_RUBY=OFF -DBUILD_WITH_YUE=OFF -DBUILD_WITH_SCHEME=OFF -DBUILD_WITH_JANET=OFF -DCMAKE_DISABLE_FIND_PACKAGE_Doxygen=ON -DCMAKE_BUILD_TYPE=Release -DBUILD_EDITORS=OFF $$CORE_ARGS_EXTRA \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -DDINGUX -fomit-frame-pointer -mhard-float" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -DDINGUX -fomit-frame-pointer -mhard-float" -DCMAKE_C_FLAGS_RELEASE="-DPOOR_CLIB -fno-tree-vrp"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target tic80_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_TIC80_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/core -name tic80_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/tic80_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/tic80_libretro.so
endef

$(eval $(generic-package))
