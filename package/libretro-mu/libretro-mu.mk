################################################################################
#
# libretro-mu
#
################################################################################

LIBRETRO_MU_VERSION = afaeb157b8ba38a4a9bdf426ba663f7efb2cc6f8
LIBRETRO_MU_SITE = https://git.libretro.com/libretro/Mu.git
LIBRETRO_MU_SITE_METHOD = git
LIBRETRO_MU_GIT_SUBMODULES = YES
LIBRETRO_MU_LICENSE = see upstream
LIBRETRO_MU_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_MU_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc  \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target mu_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_MU_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name mu_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/mu_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/mu_libretro.so
endef

$(eval $(generic-package))
