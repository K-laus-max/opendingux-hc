################################################################################
#
# libretro-mcsoftserve
#
################################################################################

LIBRETRO_MCSOFTSERVE_VERSION = 9b7afb96c4b0454b47088f9c1ea07c93b32b3cbc
LIBRETRO_MCSOFTSERVE_SITE = https://git.libretro.com/libretro/McSoftServe.git
LIBRETRO_MCSOFTSERVE_SITE_METHOD = git
LIBRETRO_MCSOFTSERVE_GIT_SUBMODULES = YES
LIBRETRO_MCSOFTSERVE_LICENSE = see upstream
LIBRETRO_MCSOFTSERVE_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_MCSOFTSERVE_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc  \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target mcsoftserve_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_MCSOFTSERVE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name mcsoftserve_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/mcsoftserve_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mcsoftserve_libretro.so
endef

$(eval $(generic-package))
