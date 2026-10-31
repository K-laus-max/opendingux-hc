# libretro cores: OpenDingux's -fipa-pta makes some big translation units
# (ChaiScript bindings, TIC-80's fft.c) compile for hours.
LIBRETRO_CORE_CFLAGS = -fno-ipa-pta

include $(sort $(wildcard $(BR2_EXTERNAL_OPENDINGUX_HC_PATH)/package/*/*.mk))

# Build the hcfb video driver (added by patches/sdl*/0100-*.patch) into the
# OpenDingux SDL 1.2 fork and SDL 2.
SDL_CONF_OPTS += --enable-video-hcfb
SDL2_CONF_OPTS += --enable-video-hcfb
