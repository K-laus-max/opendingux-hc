################################################################################
#
# libretro-anarch
#
################################################################################

LIBRETRO_ANARCH_VERSION = 187050344ef440c4eaf3135304a020093564fa3f
LIBRETRO_ANARCH_SITE = https://git.libretro.com/libretro/anarch-libretro.git
LIBRETRO_ANARCH_SITE_METHOD = git
LIBRETRO_ANARCH_GIT_SUBMODULES = YES
LIBRETRO_ANARCH_LICENSE = see upstream
LIBRETRO_ANARCH_DEPENDENCIES = libretro-core-info $(BR2_CMAKE_HOST_DEPENDENCY)

define LIBRETRO_ANARCH_BUILD_CMDS
	cd $(@D) && $(TARGET_MAKE_ENV) $(BR2_CMAKE) . -Bbuild-odhc -DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE=$(HOST_DIR)/share/buildroot/toolchainfile.cmake \
		-DCMAKE_C_FLAGS="$(TARGET_CFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math" \
		-DCMAKE_CXX_FLAGS="$(TARGET_CXXFLAGS) $(LIBRETRO_CORE_CFLAGS) -fomit-frame-pointer -ffast-math"
	$(TARGET_MAKE_ENV) $(BR2_CMAKE) --build $(@D)/build-odhc --target anarch_libretro -- -j$(PARALLEL_JOBS)
endef

define LIBRETRO_ANARCH_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $$(find $(@D)/build-odhc $(@D)/. -name anarch_libretro.so | head -n1) \
		$(TARGET_DIR)/usr/lib/libretro/anarch_libretro.so
	$(TARGET_STRIP) --strip-unneeded $(TARGET_DIR)/usr/lib/libretro/anarch_libretro.so
endef

$(eval $(generic-package))
