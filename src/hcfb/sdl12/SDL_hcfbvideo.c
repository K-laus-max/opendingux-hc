/*
    SDL - Simple DirectMedia Layer
    hcfb video driver for HiChip HC16xx handhelds (OpenDingux-HC).

    The application always draws into a system-memory shadow surface which is
    scaled/rotated into /dev/fb0 on SDL_Flip()/SDL_UpdateRects().  Built-in
    buttons are read from the vendor cubevol shared memory and reported as the
    OpenDingux (GCW Zero) keyboard layout.

    SPDX-License-Identifier: LGPL-2.1-or-later
*/
#include "SDL_config.h"

#include "SDL_video.h"
#include "SDL_mouse.h"
#include "../SDL_sysvideo.h"
#include "../SDL_pixels_c.h"
#include "../../events/SDL_events_c.h"

#include "hcfb_common.h"

#define HCFBVID_DRIVER_NAME "hcfb"

struct SDL_PrivateVideoData {
    hcfb_t fb;
    int fb_open;
    void *buffer;
    int w, h, pitch, fmt;
    uint32_t last_keys;
    SDL_Rect mode_640;
    SDL_Rect *modes[2];
};

#define _THIS SDL_VideoDevice *this

/* OpenDingux / GCW Zero key layout, indexed by joy_key bit number. */
static const SDLKey hcfb_keymap[HCFB_KEY_COUNT] = {
    SDLK_ESCAPE,    /* 0  SELECT */
    SDLK_KP_DIVIDE, /* 1  L3 */
    SDLK_KP_PERIOD, /* 2  R3 */
    SDLK_RETURN,    /* 3  START */
    SDLK_UP,        /* 4  UP */
    SDLK_RIGHT,     /* 5  RIGHT */
    SDLK_DOWN,      /* 6  DOWN */
    SDLK_LEFT,      /* 7  LEFT */
    SDLK_PAGEUP,    /* 8  L2 */
    SDLK_PAGEDOWN,  /* 9  R2 */
    SDLK_TAB,       /* 10 L */
    SDLK_BACKSPACE, /* 11 R */
    SDLK_SPACE,     /* 12 X */
    SDLK_LCTRL,     /* 13 A */
    SDLK_LALT,      /* 14 B */
    SDLK_LSHIFT,    /* 15 Y */
    SDLK_HOME,      /* 16 FN (OpenDingux power/menu key) */
};

static void HCFB_InitOSKeymap(_THIS)
{
}

static void HCFB_PumpEvents(_THIS)
{
    struct SDL_PrivateVideoData *hd = this->hidden;
    uint32_t now = hcfb_poll_keys(&hd->fb);
    uint32_t changed = now ^ hd->last_keys;
    int i;

    if (!changed)
        return;
    for (i = 0; i < HCFB_KEY_COUNT; i++) {
        uint32_t bit = 1u << i;
        SDL_keysym keysym;
        if (!(changed & bit))
            continue;
        SDL_memset(&keysym, 0, sizeof(keysym));
        keysym.scancode = (Uint8)i;
        keysym.sym = hcfb_keymap[i];
        keysym.mod = KMOD_NONE;
        SDL_PrivateKeyboard((now & bit) ? SDL_PRESSED : SDL_RELEASED, &keysym);
    }
    hd->last_keys = now;
}

static int HCFB_Available(void)
{
    const char *envr = SDL_getenv("SDL_VIDEODRIVER");
    if (envr && SDL_strcmp(envr, HCFBVID_DRIVER_NAME) != 0)
        return 0;
    return access(SDL_getenv("HCFB_DEVICE") ? SDL_getenv("HCFB_DEVICE") : "/dev/fb0", R_OK | W_OK) == 0;
}

static void HCFB_DeleteDevice(SDL_VideoDevice *device)
{
    SDL_free(device->hidden);
    SDL_free(device);
}

static int HCFB_VideoInit(_THIS, SDL_PixelFormat *vformat)
{
    struct SDL_PrivateVideoData *hd = this->hidden;

    if (hcfb_open(&hd->fb) < 0) {
        SDL_SetError("hcfb: cannot open framebuffer");
        return -1;
    }
    hd->fb_open = 1;

    vformat->BitsPerPixel = 16;
    vformat->BytesPerPixel = 2;
    vformat->Rmask = 0xf800;
    vformat->Gmask = 0x07e0;
    vformat->Bmask = 0x001f;

    hd->mode_640.w = (Uint16)hd->fb.log_w;
    hd->mode_640.h = (Uint16)hd->fb.log_h;
    /* Only the panel size is listed, but with handles_any_size SDL accepts
     * any mode that fits in it unchanged (the scaler stretches it), while
     * "largest supported mode" probes (e.g. GMenu2X) settle on the panel. */
    hd->modes[0] = &hd->mode_640;
    hd->modes[1] = NULL;
    this->handles_any_size = 1;

    this->info.current_w = hd->fb.log_w;
    this->info.current_h = hd->fb.log_h;
    this->info.wm_available = 0;
    this->info.hw_available = 0;
    return 0;
}

static SDL_Rect **HCFB_ListModes(_THIS, SDL_PixelFormat *format, Uint32 flags)
{
    if (format->BitsPerPixel != 8 && format->BitsPerPixel != 16 && format->BitsPerPixel != 32)
        return NULL;
    return this->hidden->modes;
}

static SDL_Surface *HCFB_SetVideoMode(_THIS, SDL_Surface *current,
                                      int width, int height, int bpp, Uint32 flags)
{
    struct SDL_PrivateVideoData *hd = this->hidden;
    Uint32 rmask = 0, gmask = 0, bmask = 0;
    int pitch;

    if (width <= 0 || height <= 0) {
        width = hd->fb.log_w;
        height = hd->fb.log_h;
    }
    if (bpp == 24)
        bpp = 32;
    if (bpp != 8 && bpp != 16 && bpp != 32)
        bpp = 16;

    if (bpp == 16) {
        rmask = 0xf800; gmask = 0x07e0; bmask = 0x001f;
        hd->fmt = HCFB_FMT_RGB565;
    } else if (bpp == 32) {
        rmask = 0x00ff0000; gmask = 0x0000ff00; bmask = 0x000000ff;
        hd->fmt = HCFB_FMT_XRGB8888;
    } else {
        hd->fmt = HCFB_FMT_PAL8;
    }

    pitch = (width * (bpp / 8) + 3) & ~3;
    SDL_free(hd->buffer);
    hd->buffer = SDL_calloc(1, (size_t)pitch * height);
    if (!hd->buffer) {
        SDL_OutOfMemory();
        return NULL;
    }
    if (!SDL_ReallocFormat(current, bpp, rmask, gmask, bmask, 0)) {
        SDL_free(hd->buffer);
        hd->buffer = NULL;
        SDL_SetError("hcfb: couldn't allocate pixel format");
        return NULL;
    }

    /* Keep double buffering semantics so SDL_Flip() calls us. */
    current->flags = SDL_SWSURFACE | SDL_FULLSCREEN | (flags & SDL_HWPALETTE);
    current->w = width;
    current->h = height;
    current->pitch = (Uint16)pitch;
    current->pixels = hd->buffer;
    hd->w = width;
    hd->h = height;
    hd->pitch = pitch;
    SDL_ShowCursor(SDL_DISABLE);
    return current;
}

static int HCFB_AllocHWSurface(_THIS, SDL_Surface *surface)
{
    return -1;
}

static void HCFB_FreeHWSurface(_THIS, SDL_Surface *surface)
{
}

static int HCFB_LockHWSurface(_THIS, SDL_Surface *surface)
{
    return 0;
}

static void HCFB_UnlockHWSurface(_THIS, SDL_Surface *surface)
{
}

static void HCFB_UpdateRects(_THIS, int numrects, SDL_Rect *rects)
{
    struct SDL_PrivateVideoData *hd = this->hidden;
    if (hd->buffer && numrects > 0)
        hcfb_present(&hd->fb, hd->buffer, hd->w, hd->h, hd->pitch, hd->fmt);
}

static int HCFB_SetColors(_THIS, int firstcolor, int ncolors, SDL_Color *colors)
{
    struct SDL_PrivateVideoData *hd = this->hidden;
    int i;
    for (i = 0; i < ncolors && firstcolor + i < 256; i++)
        hd->fb.pal[firstcolor + i] = 0xff000000u | ((uint32_t)colors[i].r << 16) |
                                     ((uint32_t)colors[i].g << 8) | colors[i].b;
    return 1;
}

static void HCFB_VideoQuit(_THIS)
{
    struct SDL_PrivateVideoData *hd = this->hidden;
    if (this->screen && this->screen->pixels == hd->buffer)
        this->screen->pixels = NULL;
    SDL_free(hd->buffer);
    hd->buffer = NULL;
    if (hd->fb_open)
        hcfb_close(&hd->fb);
    hd->fb_open = 0;
}

static SDL_VideoDevice *HCFB_CreateDevice(int devindex)
{
    SDL_VideoDevice *device;

    device = (SDL_VideoDevice *)SDL_malloc(sizeof(SDL_VideoDevice));
    if (device) {
        SDL_memset(device, 0, sizeof(*device));
        device->hidden = (struct SDL_PrivateVideoData *)SDL_malloc(sizeof(*device->hidden));
    }
    if (!device || !device->hidden) {
        SDL_OutOfMemory();
        SDL_free(device);
        return NULL;
    }
    SDL_memset(device->hidden, 0, sizeof(*device->hidden));

    device->VideoInit = HCFB_VideoInit;
    device->ListModes = HCFB_ListModes;
    device->SetVideoMode = HCFB_SetVideoMode;
    device->SetColors = HCFB_SetColors;
    device->UpdateRects = HCFB_UpdateRects;
    device->VideoQuit = HCFB_VideoQuit;
    device->AllocHWSurface = HCFB_AllocHWSurface;
    device->LockHWSurface = HCFB_LockHWSurface;
    device->UnlockHWSurface = HCFB_UnlockHWSurface;
    device->FreeHWSurface = HCFB_FreeHWSurface;
    device->InitOSKeymap = HCFB_InitOSKeymap;
    device->PumpEvents = HCFB_PumpEvents;
    device->free = HCFB_DeleteDevice;
    return device;
}

VideoBootStrap HCFB_bootstrap = {
    HCFBVID_DRIVER_NAME, "HiChip HC16xx framebuffer",
    HCFB_Available, HCFB_CreateDevice
};
