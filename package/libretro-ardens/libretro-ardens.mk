################################################################################
#
# libretro-ardens
#
################################################################################

LIBRETRO_ARDENS_VERSION = e811cc6be72c8a802bd3265a84daf4165c177b93
LIBRETRO_ARDENS_SITE = https://git.libretro.com/libretro/Ardens.git
LIBRETRO_ARDENS_SITE_METHOD = git
LIBRETRO_ARDENS_GIT_SUBMODULES = YES
LIBRETRO_ARDENS_LICENSE = see upstream
LIBRETRO_ARDENS_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_ARDENS_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc -DCMAKE_BUILD_TYPE=Release -DARDENS_LIBRETRO=1 \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target ardens_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_ARDENS_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name ardens_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/ardens_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/ardens_libretro.so
endef

$(eval $(generic-package))
