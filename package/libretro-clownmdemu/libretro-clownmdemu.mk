################################################################################
#
# libretro-clownmdemu
#
################################################################################

LIBRETRO_CLOWNMDEMU_VERSION = d43c2708b0a31c285ce16724b6c4a2e92af07346
LIBRETRO_CLOWNMDEMU_SITE = https://git.libretro.com/libretro/clownmdemu-libretro.git
LIBRETRO_CLOWNMDEMU_SITE_METHOD = git
LIBRETRO_CLOWNMDEMU_GIT_SUBMODULES = YES
LIBRETRO_CLOWNMDEMU_LICENSE = see upstream
LIBRETRO_CLOWNMDEMU_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_CLOWNMDEMU_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc -DUNITY_BUILD=ON \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target clownmdemu_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_CLOWNMDEMU_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name clownmdemu_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/clownmdemu_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/clownmdemu_libretro.so
endef

$(eval $(generic-package))
