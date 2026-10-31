################################################################################
#
# libretro-mojozork
#
################################################################################

LIBRETRO_MOJOZORK_VERSION = ff7e00742a00acec8e175ddefb97520fb270df2d
LIBRETRO_MOJOZORK_SITE = https://git.libretro.com/libretro/mojozork.git
LIBRETRO_MOJOZORK_SITE_METHOD = git
LIBRETRO_MOJOZORK_GIT_SUBMODULES = YES
LIBRETRO_MOJOZORK_LICENSE = see upstream
LIBRETRO_MOJOZORK_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_MOJOZORK_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc -DLIBRETRO=ON \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target mojozork_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_MOJOZORK_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name mojozork_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/mojozork_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mojozork_libretro.so
endef

$(eval $(generic-package))
