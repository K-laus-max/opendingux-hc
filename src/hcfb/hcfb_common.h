/*
 * hcfb_common.h - shared display/input backend for HiChip HC16xx handhelds
 * (R36S V2.6(0712), R36SX, R36HD, GB350, SF3000/SF3100/SF3500 family).
 *
 * Header-only so it can be dropped into both the SDL 1.2 and SDL 2 trees.
 *
 * Display: the vendor kernel only exposes /dev/fb0 ("hcfb").  Frames are
 * scaled (and rotated on portrait panels) in software into the framebuffer,
 * optionally letting the hcfb/DE hardware scale a mode that matches the
 * source size (HCFB_SCALER=hw, unverified on hardware so not the default).
 *
 * Input: there is no evdev device for the built-in controls.  The vendor
 * daemon cubevol publishes the button state as a 32-bit mask in SysV shared
 * memory keyed by ftok("/tmp/joy_key", 'a').
 *
 * Environment overrides:
 *   HCFB_DEVICE   framebuffer node (default /dev/fb0)
 *   HCFB_ROTATE   0/90/180/270 clockwise (default: 360 - device tree rotate)
 *   HCFB_PANEL    WxH physical panel scan size (default: device tree timing)
 *   HCFB_SCALE    aspect | integer | fullscreen (default aspect)
 *   HCFB_SCALER   sw | hw (default sw)
 *   HCFB_BPP      16 | 32 framebuffer depth in sw mode (default 32)
 *
 * SPDX-License-Identifier: Zlib
 */
#ifndef HCFB_COMMON_H
#define HCFB_COMMON_H

#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/ipc.h>
#include <sys/mman.h>
#include <sys/shm.h>
#include <unistd.h>
#include <linux/fb.h>

/*
 * HiChip display ioctls (hcuapi/fb.h, hcuapi/dis.h of the HCRTOS SDK).  The
 * hcfb driver scales its layer to the screen by h_mul/h_div, v_mul/v_div;
 * the device tree default (720x1280 -> 1920x1080) is wrong for any mode we
 * set, so the scale must be programmed after every mode change, exactly as
 * the vendor driver.so does.
 */
struct hcfb_layer_scale { uint16_t h_div, v_div, h_mul, v_mul; };
struct hcfb_lefttop_pos { uint16_t left, top; };
struct hcfb_dis_screen_info { int distype; uint16_t x, y, w, h; };
#define HCFB_IOCBASE 13
#define HCFB_DIS_IOCBASE 14
#define HCFBIOSET_SCALE _IOW(HCFB_IOCBASE, 0, struct hcfb_layer_scale)
#define HCFBIOSET_SET_LEFTTOP_POS _IOW(HCFB_IOCBASE, 5, struct hcfb_lefttop_pos)
#define HCFB_DIS_GET_SCREEN_INFO _IOWR(HCFB_DIS_IOCBASE, 12, struct hcfb_dis_screen_info)
#define HCFB_DIS_TYPE_HD 1

#if defined(__GNUC__)
#define HCFB_FN static __attribute__((unused))
#else
#define HCFB_FN static
#endif

/* cubevol joy_key bits (see Witali/r36sx_disasm homebrew/common/hardware.h) */
#define HCFB_KEY_SELECT 0x00000001u
#define HCFB_KEY_L3     0x00000002u
#define HCFB_KEY_R3     0x00000004u
#define HCFB_KEY_START  0x00000008u
#define HCFB_KEY_UP     0x00000010u
#define HCFB_KEY_RIGHT  0x00000020u
#define HCFB_KEY_DOWN   0x00000040u
#define HCFB_KEY_LEFT   0x00000080u
#define HCFB_KEY_L2     0x00000100u
#define HCFB_KEY_R2     0x00000200u
#define HCFB_KEY_L      0x00000400u
#define HCFB_KEY_R      0x00000800u
#define HCFB_KEY_X      0x00001000u
#define HCFB_KEY_A      0x00002000u
#define HCFB_KEY_B      0x00004000u
#define HCFB_KEY_Y      0x00008000u
#define HCFB_KEY_FN     0x00010000u
#define HCFB_KEY_COUNT  17

enum hcfb_format { HCFB_FMT_PAL8, HCFB_FMT_RGB565, HCFB_FMT_XRGB8888 };
enum hcfb_scale { HCFB_SCALE_ASPECT, HCFB_SCALE_INTEGER, HCFB_SCALE_FULL };

typedef struct hcfb {
    int fd;
    struct fb_var_screeninfo var, orig_var;
    struct fb_fix_screeninfo fix;
    uint8_t *mem;
    size_t memlen;
    int rotate;           /* clockwise degrees applied when writing to fb */
    int scale;            /* enum hcfb_scale */
    int want_hw;          /* HCFB_SCALER=hw */
    int hw_active;        /* fb currently in a source-sized mode */
    int hw_failed_w, hw_failed_h;
    int panel_w, panel_h; /* physical scan size of the fb mode we use */
    int screen_w, screen_h; /* display engine screen (DIS_GET_SCREEN_INFO) */
    int log_w, log_h;     /* logical (landscape) size seen by applications */
    int sw_bpp;
    int pages, page;
    /* destination rectangle cache for clearing borders */
    int last_dx, last_dy, last_dw, last_dh, clear_frames;
    uint32_t *xmap;
    int xmap_cap;
    uint32_t pal[256];
    /* input */
    int shmid;
    const volatile uint32_t *keys;
    unsigned input_retry;
} hcfb_t;

HCFB_FN int hcfb__dt_u32(const char *path, uint32_t *out)
{
    unsigned char b[4];
    int fd = open(path, O_RDONLY);
    if (fd < 0)
        return -1;
    if (read(fd, b, 4) != 4) {
        close(fd);
        return -1;
    }
    close(fd);
    *out = ((uint32_t)b[0] << 24) | ((uint32_t)b[1] << 16) | ((uint32_t)b[2] << 8) | b[3];
    return 0;
}

/* Physical panel size and rotation from the vendor device tree. */
HCFB_FN void hcfb__probe_panel(hcfb_t *fb, int *pw, int *ph)
{
    static const char *const timing =
        "/proc/device-tree/hcrtos/de-engine/VPInitInfo/rgb-cfg/timing-para/";
    char path[160];
    uint32_t v, w = 0, h = 0;
    const char *env;

    snprintf(path, sizeof(path), "%sh-active-len", timing);
    if (hcfb__dt_u32(path, &v) == 0)
        w = v;
    snprintf(path, sizeof(path), "%sv-active-len", timing);
    if (hcfb__dt_u32(path, &v) == 0)
        h = v;
    /* The device tree gives the panel mounting (270 on SF3000-class units);
     * the frame has to be turned the other way: those units present their
     * portrait framebuffer clockwise (TreeFrogUI, validated on hardware). */
    if (hcfb__dt_u32("/proc/device-tree/hcrtos/rotate/rotate", &v) == 0)
        fb->rotate = (int)((360 - v % 360) % 360);

    env = getenv("HCFB_PANEL");
    if (env) {
        unsigned ew, eh;
        if (sscanf(env, "%ux%u", &ew, &eh) == 2) {
            w = ew;
            h = eh;
        }
    }
    env = getenv("HCFB_ROTATE");
    if (env)
        fb->rotate = atoi(env);
    if (fb->rotate != 90 && fb->rotate != 180 && fb->rotate != 270)
        fb->rotate = 0;
    if (w < 64 || h < 64 || w > 4096 || h > 4096) {
        w = 640;
        h = 480;
    }
    *pw = (int)w;
    *ph = (int)h;
}

HCFB_FN void hcfb__set_bitfields(struct fb_var_screeninfo *v, int bpp)
{
    v->bits_per_pixel = (uint32_t)bpp;
    memset(&v->red, 0, sizeof(v->red));
    memset(&v->green, 0, sizeof(v->green));
    memset(&v->blue, 0, sizeof(v->blue));
    memset(&v->transp, 0, sizeof(v->transp));
    if (bpp == 16) {
        v->red.offset = 11; v->red.length = 5;
        v->green.offset = 5; v->green.length = 6;
        v->blue.offset = 0; v->blue.length = 5;
    } else {
        v->red.offset = 16; v->red.length = 8;
        v->green.offset = 8; v->green.length = 8;
        v->blue.offset = 0; v->blue.length = 8;
        v->transp.offset = 24; v->transp.length = 8;
    }
}

HCFB_FN void hcfb__unmap(hcfb_t *fb)
{
    if (fb->mem && fb->mem != MAP_FAILED)
        munmap(fb->mem, fb->memlen);
    fb->mem = NULL;
    fb->memlen = 0;
}

HCFB_FN int hcfb__map(hcfb_t *fb)
{
    void *p;
    if (ioctl(fb->fd, FBIOGET_FSCREENINFO, &fb->fix) < 0 ||
        ioctl(fb->fd, FBIOGET_VSCREENINFO, &fb->var) < 0)
        return -1;
    if (fb->mem && fb->memlen == fb->fix.smem_len)
        goto pages;
    hcfb__unmap(fb);
    p = mmap(NULL, fb->fix.smem_len, PROT_READ | PROT_WRITE, MAP_SHARED, fb->fd, 0);
    if (p == MAP_FAILED)
        return -1;
    fb->mem = (uint8_t *)p;
    fb->memlen = fb->fix.smem_len;
pages:
    fb->pages = 1;
    if (fb->var.yres && fb->fix.line_length &&
        fb->var.yres_virtual >= fb->var.yres * 2 &&
        (size_t)fb->fix.line_length * fb->var.yres * 2 <= fb->memlen)
        fb->pages = 2;
    fb->page = 0;
    return 0;
}

/* Screen size the display engine scales layers to; falls back to the panel. */
HCFB_FN void hcfb__probe_screen(hcfb_t *fb)
{
    struct hcfb_dis_screen_info si;
    int fd = open("/dev/dis", O_RDWR | O_CLOEXEC);
    fb->screen_w = fb->panel_w;
    fb->screen_h = fb->panel_h;
    if (fd < 0)
        return;
    memset(&si, 0, sizeof(si));
    si.distype = HCFB_DIS_TYPE_HD;
    if (ioctl(fd, HCFB_DIS_GET_SCREEN_INFO, &si) == 0 && si.w >= 64 && si.h >= 64) {
        fb->screen_w = si.w;
        fb->screen_h = si.h;
    }
    close(fd);
}

/* Show the current fb mode as a w x h rectangle at (x, y) on the screen. */
HCFB_FN void hcfb__set_scale(hcfb_t *fb, int x, int y, int w, int h)
{
    struct hcfb_layer_scale sc;
    struct hcfb_lefttop_pos pos;
    sc.h_div = (uint16_t)fb->var.xres;
    sc.v_div = (uint16_t)fb->var.yres;
    sc.h_mul = (uint16_t)w;
    sc.v_mul = (uint16_t)h;
    (void)ioctl(fb->fd, HCFBIOSET_SCALE, &sc);
    pos.left = (uint16_t)x;
    pos.top = (uint16_t)y;
    (void)ioctl(fb->fd, HCFBIOSET_SET_LEFTTOP_POS, &pos);
}

/* Program a mode; returns 0 when the driver accepted exactly what we asked. */
HCFB_FN int hcfb__set_mode(hcfb_t *fb, int w, int h, int bpp)
{
    struct fb_var_screeninfo v = fb->var;
    v.xres = v.xres_virtual = (uint32_t)w;
    v.yres = (uint32_t)h;
    v.yres_virtual = (uint32_t)h * 2;
    v.xoffset = v.yoffset = 0;
    v.activate = FB_ACTIVATE_NOW;
    hcfb__set_bitfields(&v, bpp);
    if (ioctl(fb->fd, FBIOPUT_VSCREENINFO, &v) < 0) {
        v.yres_virtual = (uint32_t)h; /* retry single buffered */
        if (ioctl(fb->fd, FBIOPUT_VSCREENINFO, &v) < 0)
            return -1;
    }
    if (hcfb__map(fb) < 0)
        return -1;
    if ((int)fb->var.xres != w || (int)fb->var.yres != h ||
        (int)fb->var.bits_per_pixel != bpp ||
        (size_t)fb->fix.line_length * (size_t)h > fb->memlen)
        return -1;
    return 0;
}

/* Native (software scaled) mode: fb scan size equals the physical panel. */
HCFB_FN int hcfb__native_mode(hcfb_t *fb)
{
    if (hcfb__set_mode(fb, fb->panel_w, fb->panel_h, fb->sw_bpp) < 0) {
        /* Keep whatever the driver gives us and adapt to it. */
        if (hcfb__map(fb) < 0 || !fb->var.xres || !fb->var.yres)
            return -1;
        if (fb->var.bits_per_pixel != 16 && fb->var.bits_per_pixel != 32)
            return -1;
        fb->panel_w = (int)fb->var.xres;
        fb->panel_h = (int)fb->var.yres;
    }
    fb->hw_active = 0;
    hcfb__set_scale(fb, 0, 0, fb->screen_w, fb->screen_h);
    if (fb->rotate == 90 || fb->rotate == 270) {
        fb->log_w = fb->panel_h;
        fb->log_h = fb->panel_w;
    } else {
        fb->log_w = fb->panel_w;
        fb->log_h = fb->panel_h;
    }
    fb->clear_frames = fb->pages + 1;
    return 0;
}

HCFB_FN int hcfb_open(hcfb_t *fb)
{
    const char *env, *dev;
    int pw, ph;

    memset(fb, 0, sizeof(*fb));
    fb->fd = -1;
    fb->shmid = -1;
    hcfb__probe_panel(fb, &pw, &ph);
    fb->panel_w = pw;
    fb->panel_h = ph;
    fb->log_w = (fb->rotate == 90 || fb->rotate == 270) ? ph : pw;
    fb->log_h = (fb->rotate == 90 || fb->rotate == 270) ? pw : ph;

    env = getenv("HCFB_SCALE");
    fb->scale = HCFB_SCALE_ASPECT;
    if (env && !strcmp(env, "integer"))
        fb->scale = HCFB_SCALE_INTEGER;
    else if (env && (!strcmp(env, "fullscreen") || !strcmp(env, "full")))
        fb->scale = HCFB_SCALE_FULL;
    env = getenv("HCFB_SCALER");
    fb->want_hw = env && !strcmp(env, "hw") && fb->rotate == 0;
    env = getenv("HCFB_BPP");
    fb->sw_bpp = (env && atoi(env) == 16) ? 16 : 32;

    dev = getenv("HCFB_DEVICE");
    fb->fd = open(dev ? dev : "/dev/fb0", O_RDWR | O_CLOEXEC);
    if (fb->fd < 0)
        return -1;
    if (ioctl(fb->fd, FBIOGET_VSCREENINFO, &fb->orig_var) < 0) {
        close(fb->fd);
        fb->fd = -1;
        return -1;
    }
    fb->var = fb->orig_var;
    hcfb__probe_screen(fb);
    if (hcfb__native_mode(fb) < 0) {
        hcfb__unmap(fb);
        close(fb->fd);
        fb->fd = -1;
        return -1;
    }
    (void)ioctl(fb->fd, FBIOBLANK, FB_BLANK_UNBLANK);
    return 0;
}

HCFB_FN void hcfb_close(hcfb_t *fb)
{
    if (fb->mem)
        memset(fb->mem, 0, fb->memlen);
    if (fb->fd >= 0) {
        fb->orig_var.activate = FB_ACTIVATE_NOW;
        fb->orig_var.xoffset = fb->orig_var.yoffset = 0;
        (void)ioctl(fb->fd, FBIOPUT_VSCREENINFO, &fb->orig_var);
    }
    hcfb__unmap(fb);
    if (fb->fd >= 0)
        close(fb->fd);
    fb->fd = -1;
    free(fb->xmap);
    fb->xmap = NULL;
    fb->xmap_cap = 0;
    if (fb->keys)
        shmdt((const void *)fb->keys);
    fb->keys = NULL;
}

HCFB_FN void hcfb_set_palette(hcfb_t *fb, int first, int n, const uint8_t (*rgb)[3])
{
    int i;
    for (i = 0; i < n && first + i < 256; i++)
        fb->pal[first + i] = 0xff000000u | ((uint32_t)rgb[i][0] << 16) |
                             ((uint32_t)rgb[i][1] << 8) | rgb[i][2];
}

HCFB_FN inline uint32_t hcfb__px32(const uint8_t *row, int x, int fmt, const uint32_t *pal)
{
    if (fmt == HCFB_FMT_XRGB8888) {
        uint32_t v;
        memcpy(&v, row + (size_t)x * 4, 4);
        return v | 0xff000000u;
    } else if (fmt == HCFB_FMT_RGB565) {
        uint16_t v;
        uint32_t r, g, b;
        memcpy(&v, row + (size_t)x * 2, 2);
        r = (v >> 11) & 31; g = (v >> 5) & 63; b = v & 31;
        return 0xff000000u | ((r << 3 | r >> 2) << 16) | ((g << 2 | g >> 4) << 8) | (b << 3 | b >> 2);
    }
    return pal[row[x]];
}

HCFB_FN inline uint16_t hcfb__to565(uint32_t c)
{
    return (uint16_t)(((c >> 8) & 0xf800) | ((c >> 5) & 0x07e0) | ((c >> 3) & 0x001f));
}

HCFB_FN uint8_t *hcfb__backbuffer(hcfb_t *fb)
{
    int page = fb->pages > 1 ? fb->page ^ 1 : 0;
    return fb->mem + (size_t)page * fb->fix.line_length * fb->var.yres;
}

HCFB_FN void hcfb__flip(hcfb_t *fb)
{
    if (fb->pages > 1) {
        struct fb_var_screeninfo v = fb->var;
        fb->page ^= 1;
        v.yoffset = (uint32_t)fb->page * fb->var.yres;
        v.xoffset = 0;
        if (ioctl(fb->fd, FBIOPAN_DISPLAY, &v) < 0) {
            /* Panning unsupported: fall back to single buffering. */
            fb->pages = 1;
            fb->page = 0;
        }
    }
}

/* Try to let the hardware scale a source-sized mode. */
HCFB_FN int hcfb__try_hw(hcfb_t *fb, int w, int h, int fmt)
{
    int bpp = fmt == HCFB_FMT_RGB565 ? 16 : 32;
    if (fb->hw_active && (int)fb->var.xres == w && (int)fb->var.yres == h &&
        (int)fb->var.bits_per_pixel == bpp)
        return 1;
    if (fb->hw_failed_w == w && fb->hw_failed_h == h)
        return 0;
    if (hcfb__set_mode(fb, w, h, bpp) == 0) {
        fb->hw_active = 1;
        fb->last_dw = fb->last_dh = 0;
        return 1;
    }
    fb->hw_failed_w = w;
    fb->hw_failed_h = h;
    hcfb__native_mode(fb);
    return 0;
}

HCFB_FN void hcfb__fill_rect(hcfb_t *fb, uint8_t *dst, int x, int y, int w, int h)
{
    int bpp = (int)fb->var.bits_per_pixel / 8, yy;
    for (yy = y; yy < y + h; yy++)
        memset(dst + (size_t)yy * fb->fix.line_length + (size_t)x * bpp, 0, (size_t)w * bpp);
}

/* Destination rectangle for a w x h frame in a W x H area, per HCFB_SCALE. */
HCFB_FN void hcfb__fit(const hcfb_t *fb, int w, int h, int W, int H,
                       int *dx, int *dy, int *dw, int *dh)
{
    if (fb->scale == HCFB_SCALE_FULL) {
        *dw = W;
        *dh = H;
    } else if (fb->scale == HCFB_SCALE_INTEGER && w <= W && h <= H) {
        int k = W / w < H / h ? W / w : H / h;
        *dw = w * k;
        *dh = h * k;
    } else {
        *dw = W;
        *dh = (int)((int64_t)h * W / w);
        if (*dh > H) {
            *dh = H;
            *dw = (int)((int64_t)w * H / h);
        }
    }
    if (*dw < 1) *dw = 1;
    if (*dh < 1) *dh = 1;
    *dx = (W - *dw) / 2;
    *dy = (H - *dh) / 2;
}

/*
 * Present a full frame.  src is w x h pixels in fmt with the given pitch.
 * Returns 0 on success.
 */
HCFB_FN int hcfb_present(hcfb_t *fb, const void *src, int w, int h, int pitch, int fmt)
{
    const uint8_t *s = (const uint8_t *)src;
    uint8_t *dst;
    int dw, dh, dx, dy, x, y, bpp;
    uint32_t line;

    if (fb->fd < 0 || !src || w <= 0 || h <= 0)
        return -1;

    if (fb->want_hw && fmt != HCFB_FMT_PAL8 && hcfb__try_hw(fb, w, h, fmt)) {
        /* The display engine scales the source-sized layer onto the screen. */
        hcfb__fit(fb, w, h, fb->screen_w, fb->screen_h, &dx, &dy, &dw, &dh);
        if (dx != fb->last_dx || dy != fb->last_dy || dw != fb->last_dw || dh != fb->last_dh) {
            hcfb__set_scale(fb, dx, dy, dw, dh);
            fb->last_dx = dx; fb->last_dy = dy; fb->last_dw = dw; fb->last_dh = dh;
        }
        dst = hcfb__backbuffer(fb);
        line = fb->fix.line_length;
        for (y = 0; y < h; y++)
            memcpy(dst + (size_t)y * line, s + (size_t)y * pitch,
                   (size_t)w * (fmt == HCFB_FMT_RGB565 ? 2 : 4));
        hcfb__flip(fb);
        return 0;
    }
    if (fb->hw_active)
        hcfb__native_mode(fb);

    /* Destination rectangle in logical (landscape) coordinates. */
    hcfb__fit(fb, w, h, fb->log_w, fb->log_h, &dx, &dy, &dw, &dh);

    if (fb->xmap_cap < dw) {
        uint32_t *m = (uint32_t *)realloc(fb->xmap, sizeof(uint32_t) * (size_t)dw);
        if (!m)
            return -1;
        fb->xmap = m;
        fb->xmap_cap = dw;
    }
    for (x = 0; x < dw; x++)
        fb->xmap[x] = (uint32_t)((int64_t)x * w / dw);

    dst = hcfb__backbuffer(fb);
    line = fb->fix.line_length;
    bpp = (int)fb->var.bits_per_pixel;

    if (dx != fb->last_dx || dy != fb->last_dy || dw != fb->last_dw || dh != fb->last_dh)
        fb->clear_frames = fb->pages + 1;
    if (fb->clear_frames > 0) {
        hcfb__fill_rect(fb, dst, 0, 0, fb->panel_w, fb->panel_h);
        fb->clear_frames--;
        fb->last_dx = dx; fb->last_dy = dy; fb->last_dw = dw; fb->last_dh = dh;
    }

    if (fb->rotate == 0) {
        int prev = -1;
        for (y = 0; y < dh; y++) {
            int sy = (int)((int64_t)y * h / dh);
            uint8_t *drow = dst + (size_t)(dy + y) * line;
            if (sy == prev) {
                memcpy(drow + (size_t)dx * (bpp / 8), drow - line + (size_t)dx * (bpp / 8),
                       (size_t)dw * (bpp / 8));
                continue;
            }
            prev = sy;
            {
                const uint8_t *srow = s + (size_t)sy * pitch;
                if (bpp == 32 && fmt == HCFB_FMT_XRGB8888 && dw == w) {
                    memcpy(drow + (size_t)dx * 4, srow, (size_t)w * 4);
                } else if (bpp == 16 && fmt == HCFB_FMT_RGB565 && dw == w) {
                    memcpy(drow + (size_t)dx * 2, srow, (size_t)w * 2);
                } else if (bpp == 32) {
                    uint32_t *d = (uint32_t *)(void *)(drow + (size_t)dx * 4);
                    if (fmt == HCFB_FMT_RGB565 && dw == 2 * w) {
                        const uint16_t *sp = (const uint16_t *)(const void *)srow;
                        for (x = 0; x < w; x++) {
                            uint32_t c = hcfb__px32((const uint8_t *)sp, x, fmt, fb->pal);
                            d[2 * x] = c;
                            d[2 * x + 1] = c;
                        }
                    } else {
                        for (x = 0; x < dw; x++)
                            d[x] = hcfb__px32(srow, (int)fb->xmap[x], fmt, fb->pal);
                    }
                } else {
                    uint16_t *d = (uint16_t *)(void *)(drow + (size_t)dx * 2);
                    if (fmt == HCFB_FMT_RGB565) {
                        const uint16_t *sp = (const uint16_t *)(const void *)srow;
                        for (x = 0; x < dw; x++)
                            d[x] = sp[fb->xmap[x]];
                    } else {
                        for (x = 0; x < dw; x++)
                            d[x] = hcfb__to565(hcfb__px32(srow, (int)fb->xmap[x], fmt, fb->pal));
                    }
                }
            }
        }
    } else {
        /* Rotated portrait panels: walk logical pixels, write physical ones. */
        for (y = 0; y < dh; y++) {
            int sy = (int)((int64_t)y * h / dh);
            const uint8_t *srow = s + (size_t)sy * pitch;
            int ly = dy + y;
            for (x = 0; x < dw; x++) {
                int lx = dx + x, px, py;
                uint32_t c = hcfb__px32(srow, (int)fb->xmap[x], fmt, fb->pal);
                if (fb->rotate == 90) {
                    px = fb->log_h - 1 - ly;
                    py = lx;
                } else if (fb->rotate == 270) {
                    px = ly;
                    py = fb->log_w - 1 - lx;
                } else { /* 180 */
                    px = fb->log_w - 1 - lx;
                    py = fb->log_h - 1 - ly;
                }
                if (bpp == 32)
                    ((uint32_t *)(void *)(dst + (size_t)py * line))[px] = c;
                else
                    ((uint16_t *)(void *)(dst + (size_t)py * line))[px] = hcfb__to565(c);
            }
        }
    }
    hcfb__flip(fb);
    return 0;
}

/* Current button mask from cubevol (0 when the daemon is not running). */
HCFB_FN uint32_t hcfb_poll_keys(hcfb_t *fb)
{
    if (!fb->keys) {
        key_t key;
        int id;
        void *p;
        if (fb->input_retry++ % 64)  /* retry roughly once a second */
            return 0;
        key = ftok("/tmp/joy_key", 'a');
        if (key == (key_t)-1)
            return 0;
        id = shmget(key, sizeof(uint32_t), 0);
        if (id < 0)
            return 0;
        p = shmat(id, NULL, SHM_RDONLY);
        if (p == (void *)-1)
            return 0;
        fb->shmid = id;
        fb->keys = (const volatile uint32_t *)p;
    }
    return *fb->keys & 0x1ffffu;
}

#endif /* HCFB_COMMON_H */
