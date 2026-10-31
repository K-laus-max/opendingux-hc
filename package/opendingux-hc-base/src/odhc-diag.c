/*
 * odhc-diag - first-boot hardware check for OpenDingux-HC.
 *
 * Writes framebuffer/panel/memory facts to /media/sdcard/opendingux-hc/log/diag.txt
 * and shows a test card.  Every built-in button lights one box (17 boxes in
 * joy_key bit order), so input mapping can be checked on screen.
 *
 *   A      next test card (software 320x240, software 640x480, hw-scaled 320x240)
 *   X      play a 1 s 440 Hz tone through ALSA (hcauddec)
 *   B      quit
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#include <alsa/asoundlib.h>
#include <math.h>
#include "hcfb_common.h"

#define LOGFILE "/media/sdcard/opendingux-hc/log/diag.txt"

static void card(uint16_t *px, int w, int h, uint32_t keys, int screen)
{
    static const uint16_t bars[8] = { 0xffff, 0xffe0, 0x07ff, 0x07e0, 0xf81f, 0xf800, 0x001f, 0x0000 };
    int x, y, i;

    for (y = 0; y < h; y++)
        for (x = 0; x < w; x++)
            px[y * w + x] = bars[x * 8 / w];
    /* corner markers: red top-left, green top-right, blue bottom-left */
    for (y = 0; y < h / 8; y++)
        for (x = 0; x < w / 8; x++) {
            px[y * w + x] = 0xf800;
            px[y * w + (w - 1 - x)] = 0x07e0;
            px[(h - 1 - y) * w + x] = 0x001f;
        }
    /* one box per joy_key bit */
    for (i = 0; i < HCFB_KEY_COUNT; i++) {
        int bx = w / 10 + (i % 9) * (w * 8 / 10) / 9, by = h / 2 + (i / 9) * h / 8;
        uint16_t c = (keys & (1u << i)) ? 0xffff : 0x4208;
        for (y = 0; y < h / 12; y++)
            for (x = 0; x < w / 14; x++)
                px[(by + y) * w + bx + x] = c;
    }
    /* screen index marker in the top middle */
    for (i = 0; i <= screen; i++)
        for (y = 4; y < 4 + h / 20; y++)
            for (x = 0; x < w / 30; x++)
                px[y * w + w / 2 - w / 10 + i * w / 15 + x] = 0xffff;
}

static long ms_now(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

static void tone(FILE *log)
{
    long t0;
    snd_pcm_t *pcm;
    static int16_t buf[44100 * 2];
    snd_pcm_sframes_t n;
    int i, err;

    for (i = 0; i < 44100; i++)
        buf[2 * i] = buf[2 * i + 1] = (int16_t)(8000 * sin(i * 2 * M_PI * 440 / 44100));
    /* Log every step: a hang in the audio path must still leave a trace. */
    fprintf(log, "audio: open\n");
    fflush(log);
    if ((err = snd_pcm_open(&pcm, "default", SND_PCM_STREAM_PLAYBACK, 0)) < 0) {
        fprintf(log, "audio: open failed: %s\n", snd_strerror(err));
        return;
    }
    fprintf(log, "audio: set_params\n");
    fflush(log);
    if ((err = snd_pcm_set_params(pcm, SND_PCM_FORMAT_S16_LE, SND_PCM_ACCESS_RW_INTERLEAVED,
                                  2, 44100, 1, 100000)) < 0) {
        fprintf(log, "audio: set_params failed: %s\n", snd_strerror(err));
        snd_pcm_close(pcm);
        return;
    }
    fprintf(log, "audio: writei\n");
    fflush(log);
    t0 = ms_now();
    n = snd_pcm_writei(pcm, buf, 44100);
    fprintf(log, "audio: wrote %ld frames%s%s\n", (long)n, n < 0 ? ": " : "",
            n < 0 ? snd_strerror((int)n) : "");
    fflush(log);
    fprintf(log, "audio: writei took %ld ms\n", ms_now() - t0);
    snd_pcm_drain(pcm);
    /* A 1 s tone played in real time ends ~1000 ms after the first write. */
    fprintf(log, "audio: played %ld ms\n", ms_now() - t0);
    snd_pcm_close(pcm);
    fprintf(log, "audio: done\n");
}

static void dump_fb(FILE *log, const char *what, hcfb_t *fb)
{
    fprintf(log, "%s: id=%.16s %ux%u virt %ux%u bpp=%u r%u/%u g%u/%u b%u/%u line=%u smem=%u pages=%d hw=%d\n",
            what, fb->fix.id, fb->var.xres, fb->var.yres, fb->var.xres_virtual, fb->var.yres_virtual,
            fb->var.bits_per_pixel, fb->var.red.offset, fb->var.red.length, fb->var.green.offset,
            fb->var.green.length, fb->var.blue.offset, fb->var.blue.length, fb->fix.line_length,
            fb->fix.smem_len, fb->pages, fb->hw_active);
}

int main(void)
{
    static uint16_t small[320 * 240], big[640 * 480];
    FILE *log = fopen(LOGFILE, "w");
    hcfb_t fb;
    uint32_t keys, prev = 0;
    int screen = 0;
    char line[256];
    FILE *f;

    if (!log)
        log = stderr;
    if ((f = fopen("/proc/meminfo", "r"))) {
        while (fgets(line, sizeof(line), f))
            if (!strncmp(line, "MemTotal", 8) || !strncmp(line, "SwapTotal", 9))
                fputs(line, log);
        fclose(f);
    }
    if ((f = fopen("/proc/device-tree/board/label", "r"))) {
        if (fgets(line, sizeof(line), f))
            fprintf(log, "board: %s\n", line);
        fclose(f);
    }
    if (hcfb_open(&fb) < 0) {
        fprintf(log, "hcfb_open failed: %s\n", strerror(errno));
        fclose(log);
        return 1;
    }
    fprintf(log, "boot mode: %ux%u virt %ux%u bpp=%u\n", fb.orig_var.xres, fb.orig_var.yres,
            fb.orig_var.xres_virtual, fb.orig_var.yres_virtual, fb.orig_var.bits_per_pixel);
    fprintf(log, "panel %dx%d rotate=%d logical %dx%d\n", fb.panel_w, fb.panel_h, fb.rotate, fb.log_w, fb.log_h);
    dump_fb(log, "native", &fb);
    fflush(log);

    for (;;) {
        keys = hcfb_poll_keys(&fb);
        if ((keys & HCFB_KEY_B) && !(prev & HCFB_KEY_B))
            break;
        if ((keys & HCFB_KEY_X) && !(prev & HCFB_KEY_X)) {
            tone(log);
            fflush(log);
        }
        if ((keys & HCFB_KEY_A) && !(prev & HCFB_KEY_A)) {
            screen = (screen + 1) % 3;
            fb.want_hw = screen == 2;
            fb.hw_failed_w = fb.hw_failed_h = 0;
        }
        if (screen == 1) {
            card(big, 640, 480, keys, screen);
            hcfb_present(&fb, big, 640, 480, 1280, HCFB_FMT_RGB565);
        } else {
            card(small, 320, 240, keys, screen);
            hcfb_present(&fb, small, 320, 240, 640, HCFB_FMT_RGB565);
        }
        if (screen == 2 && !(prev & HCFB_KEY_A) && (keys & HCFB_KEY_A)) {
            dump_fb(log, "hw-scale attempt", &fb);
            fflush(log);
        }
        if (keys != prev) {
            fprintf(log, "keys=0x%05x\n", keys);
            fflush(log);
        }
        prev = keys;
        usleep(16000);
    }
    hcfb_close(&fb);
    fclose(log);
    return 0;
}
