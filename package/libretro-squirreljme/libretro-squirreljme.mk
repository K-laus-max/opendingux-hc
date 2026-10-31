################################################################################
#
# libretro-squirreljme
#
################################################################################

LIBRETRO_SQUIRRELJME_VERSION = 58c64581371c8ab46a3a711de3a0e8aec3829674
LIBRETRO_SQUIRRELJME_SITE = https://git.libretro.com/libretro/SquirrelJME.git
LIBRETRO_SQUIRRELJME_SITE_METHOD = git
LIBRETRO_SQUIRRELJME_GIT_SUBMODULES = YES
LIBRETRO_SQUIRRELJME_LICENSE = see upstream
LIBRETRO_SQUIRRELJME_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_SQUIRRELJME_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) SQUIRRELJME_BINARY_OUTPUT_ROOT="1" SQUIRRELJME_SPECIAL_BUILD_LIBRETRO="1" $(BR2_CMAKE) nanocoat -Bbuild-odhc  \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target squirreljme_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_SQUIRRELJME_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/nanocoat -name squirreljme_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/squirreljme_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/squirreljme_libretro.so
endef

$(eval $(generic-package))
