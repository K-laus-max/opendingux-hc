/*
  Simple DirectMedia Layer
  hcfb video driver for HiChip HC16xx handhelds (OpenDingux-HC).

  Windows are backed by a system-memory framebuffer surface which is scaled
  (and rotated on portrait panels) into /dev/fb0 on every update.  Built-in
  buttons come from the vendor cubevol shared memory: they are reported as the
  OpenDingux (GCW Zero) keyboard layout and as a virtual game controller.

  SPDX-License-Identifier: Zlib
*/
#include "../../SDL_internal.h"

#if SDL_VIDEO_DRIVER_HCFB

#include "SDL.h"
#include "SDL_hints.h"
#include "SDL_joystick.h"
#include "../SDL_sysvideo.h"
#include "../../events/SDL_events_c.h"
#include "../../events/SDL_keyboard_c.h"

#include "hcfb_common.h"

#define HCFBVID_DRIVER_NAME "hcfb"
#define HCFB_SURFACE "_SDL_HcfbSurface"

typedef struct
{
    hcfb_t fb;
    int fb_open;
    Uint32 last_keys;
    SDL_Window *window;
    SDL_Joystick *joystick;
    int joystick_index;
} HCFB_VideoData;

/* OpenDingux / GCW Zero keyboard layout, indexed by joy_key bit number. */
static const SDL_Scancode hcfb_scancodes[HCFB_KEY_COUNT] = {
    SDL_SCANCODE_ESCAPE,    /* 0  SELECT */
    SDL_SCANCODE_KP_DIVIDE, /* 1  L3 */
    SDL_SCANCODE_KP_PERIOD, /* 2  R3 */
    SDL_SCANCODE_RETURN,    /* 3  START */
    SDL_SCANCODE_UP,        /* 4  UP */
    SDL_SCANCODE_RIGHT,     /* 5  RIGHT */
    SDL_SCANCODE_DOWN,      /* 6  DOWN */
    SDL_SCANCODE_LEFT,      /* 7  LEFT */
    SDL_SCANCODE_PAGEUP,    /* 8  L2 */
    SDL_SCANCODE_PAGEDOWN,  /* 9  R2 */
    SDL_SCANCODE_TAB,       /* 10 L */
    SDL_SCANCODE_BACKSPACE, /* 11 R */
    SDL_SCANCODE_SPACE,     /* 12 X */
    SDL_SCANCODE_LCTRL,     /* 13 A */
    SDL_SCANCODE_LALT,      /* 14 B */
    SDL_SCANCODE_LSHIFT,    /* 15 Y */
    SDL_SCANCODE_HOME,      /* 16 FN */
};

/* Positional game controller layout (south = SDL "A"); -1 = trigger axis. */
static const int hcfb_buttons[HCFB_KEY_COUNT] = {
    SDL_CONTROLLER_BUTTON_BACK,          /* SELECT */
    SDL_CONTROLLER_BUTTON_LEFTSTICK,     /* L3 */
    SDL_CONTROLLER_BUTTON_RIGHTSTICK,    /* R3 */
    SDL_CONTROLLER_BUTTON_START,         /* START */
    SDL_CONTROLLER_BUTTON_DPAD_UP,       /* UP */
    SDL_CONTROLLER_BUTTON_DPAD_RIGHT,    /* RIGHT */
    SDL_CONTROLLER_BUTTON_DPAD_DOWN,     /* DOWN */
    SDL_CONTROLLER_BUTTON_DPAD_LEFT,     /* LEFT */
    -1,                                  /* L2 -> left trigger */
    -2,                                  /* R2 -> right trigger */
    SDL_CONTROLLER_BUTTON_LEFTSHOULDER,  /* L */
    SDL_CONTROLLER_BUTTON_RIGHTSHOULDER, /* R */
    SDL_CONTROLLER_BUTTON_Y,             /* X (north) */
    SDL_CONTROLLER_BUTTON_B,             /* A (east) */
    SDL_CONTROLLER_BUTTON_A,             /* B (south) */
    SDL_CONTROLLER_BUTTON_X,             /* Y (west) */
    SDL_CONTROLLER_BUTTON_GUIDE,         /* FN */
};

static void HCFB_UpdateJoystick(HCFB_VideoData *data, Uint32 now, Uint32 changed)
{
    int i;

    if (!data->joystick) {
        if (data->joystick_index == -2 || !SDL_WasInit(SDL_INIT_JOYSTICK))
            return;
        if (data->joystick_index < 0) {
            SDL_VirtualJoystickDesc desc;
            SDL_zero(desc);
            desc.version = SDL_VIRTUAL_JOYSTICK_DESC_VERSION;
            desc.type = SDL_JOYSTICK_TYPE_GAMECONTROLLER;
            desc.naxes = SDL_CONTROLLER_AXIS_MAX;
            desc.nbuttons = SDL_CONTROLLER_BUTTON_MISC1;
            desc.vendor_id = 0x1209;
            desc.product_id = 0x3650;
            desc.name = "HC16xx built-in controls";
            data->joystick_index = SDL_JoystickAttachVirtualEx(&desc);
            if (data->joystick_index < 0) {
                data->joystick_index = -2;
                return;
            }
        }
        data->joystick = SDL_JoystickOpen(data->joystick_index);
        if (!data->joystick) {
            data->joystick_index = -2;
            return;
        }
        changed = 0x1ffffu;
    }
    for (i = 0; i < HCFB_KEY_COUNT; i++) {
        Uint32 bit = 1u << i;
        if (!(changed & bit))
            continue;
        if (hcfb_buttons[i] >= 0) {
            SDL_JoystickSetVirtualButton(data->joystick, hcfb_buttons[i], (now & bit) ? SDL_PRESSED : SDL_RELEASED);
        } else {
            int axis = hcfb_buttons[i] == -1 ? SDL_CONTROLLER_AXIS_TRIGGERLEFT : SDL_CONTROLLER_AXIS_TRIGGERRIGHT;
            SDL_JoystickSetVirtualAxis(data->joystick, axis, (now & bit) ? SDL_JOYSTICK_AXIS_MAX : SDL_JOYSTICK_AXIS_MIN);
        }
    }
}

static void HCFB_PumpEvents(_THIS)
{
    HCFB_VideoData *data = (HCFB_VideoData *)_this->driverdata;
    Uint32 now = hcfb_poll_keys(&data->fb);
    Uint32 changed = now ^ data->last_keys;
    int i;

    for (i = 0; i < HCFB_KEY_COUNT; i++) {
        Uint32 bit = 1u << i;
        if (changed & bit)
            SDL_SendKeyboardKey((now & bit) ? SDL_PRESSED : SDL_RELEASED, hcfb_scancodes[i]);
    }
    if (SDL_GetHintBoolean("HCFB_JOYSTICK", SDL_TRUE))
        HCFB_UpdateJoystick(data, now, changed);
    data->last_keys = now;
}

static int HCFB_VideoInit(_THIS)
{
    HCFB_VideoData *data = (HCFB_VideoData *)_this->driverdata;
    SDL_DisplayMode mode;

    if (hcfb_open(&data->fb) < 0)
        return SDL_SetError("hcfb: cannot open framebuffer");
    data->fb_open = 1;

    SDL_zero(mode);
    mode.format = SDL_PIXELFORMAT_RGB888;
    mode.w = data->fb.log_w;
    mode.h = data->fb.log_h;
    mode.refresh_rate = 60;
    if (SDL_AddBasicVideoDisplay(&mode) < 0)
        return -1;
    SDL_AddDisplayMode(&_this->displays[0], &mode);
    /* Common lower resolutions; the scaler handles any size anyway. */
    mode.w = data->fb.log_w / 2;
    mode.h = data->fb.log_h / 2;
    SDL_AddDisplayMode(&_this->displays[0], &mode);
    mode.w = 320;
    mode.h = 240;
    if (mode.w != data->fb.log_w / 2 || mode.h != data->fb.log_h / 2)
        SDL_AddDisplayMode(&_this->displays[0], &mode);
    return 0;
}

static int HCFB_SetDisplayMode(_THIS, SDL_VideoDisplay *display, SDL_DisplayMode *mode)
{
    return 0;
}

static void HCFB_VideoQuit(_THIS)
{
    HCFB_VideoData *data = (HCFB_VideoData *)_this->driverdata;
    if (data->joystick) {
        SDL_JoystickClose(data->joystick);
        data->joystick = NULL;
    }
    if (data->fb_open)
        hcfb_close(&data->fb);
    data->fb_open = 0;
}

static int HCFB_CreateWindow(_THIS, SDL_Window *window)
{
    HCFB_VideoData *data = (HCFB_VideoData *)_this->driverdata;
    data->window = window;
    window->flags |= SDL_WINDOW_FULLSCREEN | SDL_WINDOW_SHOWN | SDL_WINDOW_INPUT_FOCUS;
    window->flags &= ~SDL_WINDOW_OPENGL;
    SDL_SetMouseFocus(window);
    SDL_SetKeyboardFocus(window);
    return 0;
}

static void HCFB_DestroyWindow(_THIS, SDL_Window *window)
{
    HCFB_VideoData *data = (HCFB_VideoData *)_this->driverdata;
    if (data->window == window)
        data->window = NULL;
}

static void HCFB_DestroyWindowFramebuffer(_THIS, SDL_Window *window)
{
    SDL_Surface *surface = (SDL_Surface *)SDL_SetWindowData(window, HCFB_SURFACE, NULL);
    SDL_FreeSurface(surface);
}

static int HCFB_CreateWindowFramebuffer(_THIS, SDL_Window *window, Uint32 *format, void **pixels, int *pitch)
{
    SDL_Surface *surface;
    int w, h;

    HCFB_DestroyWindowFramebuffer(_this, window);
    SDL_GetWindowSizeInPixels(window, &w, &h);
    surface = SDL_CreateRGBSurfaceWithFormat(0, w, h, 0, SDL_PIXELFORMAT_RGB888);
    if (!surface)
        return -1;
    SDL_SetWindowData(window, HCFB_SURFACE, surface);
    *format = SDL_PIXELFORMAT_RGB888;
    *pixels = surface->pixels;
    *pitch = surface->pitch;
    return 0;
}

static int HCFB_UpdateWindowFramebuffer(_THIS, SDL_Window *window, const SDL_Rect *rects, int numrects)
{
    HCFB_VideoData *data = (HCFB_VideoData *)_this->driverdata;
    SDL_Surface *surface = (SDL_Surface *)SDL_GetWindowData(window, HCFB_SURFACE);
    if (!surface)
        return SDL_SetError("hcfb: no window surface");
    return hcfb_present(&data->fb, surface->pixels, surface->w, surface->h, surface->pitch, HCFB_FMT_XRGB8888);
}

static void HCFB_DeleteDevice(SDL_VideoDevice *device)
{
    SDL_free(device->driverdata);
    SDL_free(device);
}

static SDL_VideoDevice *HCFB_CreateDevice(void)
{
    SDL_VideoDevice *device;
    HCFB_VideoData *data;
    const char *dev = SDL_getenv("HCFB_DEVICE");

    if (access(dev ? dev : "/dev/fb0", R_OK | W_OK) != 0)
        return NULL;
    device = (SDL_VideoDevice *)SDL_calloc(1, sizeof(SDL_VideoDevice));
    data = (HCFB_VideoData *)SDL_calloc(1, sizeof(HCFB_VideoData));
    if (!device || !data) {
        SDL_free(device);
        SDL_free(data);
        SDL_OutOfMemory();
        return NULL;
    }
    data->joystick_index = -1;
    device->driverdata = data;

    device->VideoInit = HCFB_VideoInit;
    device->VideoQuit = HCFB_VideoQuit;
    device->SetDisplayMode = HCFB_SetDisplayMode;
    device->PumpEvents = HCFB_PumpEvents;
    device->CreateSDLWindow = HCFB_CreateWindow;
    device->DestroyWindow = HCFB_DestroyWindow;
    device->CreateWindowFramebuffer = HCFB_CreateWindowFramebuffer;
    device->UpdateWindowFramebuffer = HCFB_UpdateWindowFramebuffer;
    device->DestroyWindowFramebuffer = HCFB_DestroyWindowFramebuffer;
    device->free = HCFB_DeleteDevice;
    return device;
}

VideoBootStrap HCFB_bootstrap = {
    HCFBVID_DRIVER_NAME, "HiChip HC16xx framebuffer", HCFB_CreateDevice
};

#endif /* SDL_VIDEO_DRIVER_HCFB */
