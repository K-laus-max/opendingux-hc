/*
 * ALSA external PCM plugin for the HiChip HC16xx audio decoder (/dev/auddec).
 *
 * The vendor kernel has no ALSA driver: PCM goes to the AVP co-processor via
 * /dev/auddec.  The stream is configured with a 632-byte AUDDEC_INIT block
 * (struct audio_config of the HCRTOS SDK, Dec-2025 layout), started with
 * AUDDEC_START, then fed with AvPktHd(16 bytes) + PCM packets.  The config
 * values mirror pcm_decoder_init() in the stock driver.so.
 *
 *   pcm.hcauddec { type hcauddec  device "/dev/auddec" }
 *
 * Only S16_LE stereo at the configured rate (default 44100) is offered; put
 * a "plug" PCM in front of it for conversion.
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

#include <alsa/asoundlib.h>
#include <alsa/pcm_external.h>

#define AUDDEC_INIT        0x82780301ul
#define AUDDEC_START       0x20000304ul
#define AUDDEC_CONFIG_SIZE 0x278
#define CODEC_PCM_S16LE    0x10000u

struct av_packet_header {
    int32_t pts;
    int32_t dur;
    uint32_t size_and_flag;
    uint16_t video_rotate_mode;
    uint16_t video_mirror_mode;
} __attribute__((packed));

typedef struct {
    snd_pcm_ioplug_t io;
    char *device;
    int fd;
    int poll_pipe[2];           /* always-writable fd for ALSA's poll loop */
    unsigned rate;
    uint8_t *packet;            /* header + PCM scratch */
    size_t packet_cap;
} snd_pcm_hcauddec_t;

static void put_u32(uint8_t *d, uint32_t v)
{
    d[0] = (uint8_t)v;
    d[1] = (uint8_t)(v >> 8);
    d[2] = (uint8_t)(v >> 16);
    d[3] = (uint8_t)(v >> 24);
}

static int hc_open_device(snd_pcm_hcauddec_t *hc)
{
    uint8_t cfg[AUDDEC_CONFIG_SIZE];

    if (hc->fd >= 0)
        return 0;
    hc->fd = open(hc->device, O_RDWR | O_CLOEXEC);
    if (hc->fd < 0)
        return -errno;
    memset(cfg, 0, sizeof(cfg));
    cfg[2] = 16;                        /* bits_per_coded_sample */
    cfg[3] = 2;                         /* channels */
    put_u32(cfg + 4, CODEC_PCM_S16LE);  /* codec_id */
    put_u32(cfg + 12, hc->rate);        /* sample_rate */
    put_u32(cfg + 24, 1);               /* snd_devs: I2S output */
    put_u32(cfg + 28, 100);             /* audio_flush_thres */
    put_u32(cfg + 576, 0);              /* buffering_start */
    put_u32(cfg + 580, 100);            /* buffering_end */
    if (ioctl(hc->fd, AUDDEC_INIT, cfg) < 0 || ioctl(hc->fd, AUDDEC_START, 0) < 0) {
        int err = -errno;
        close(hc->fd);
        hc->fd = -1;
        return err ? err : -EIO;
    }
    return 0;
}

static void hc_close_device(snd_pcm_hcauddec_t *hc)
{
    if (hc->fd >= 0)
        close(hc->fd);
    hc->fd = -1;
}

static int write_all(int fd, const uint8_t *p, size_t n)
{
    unsigned stalls = 0;
    while (n) {
        ssize_t w = write(fd, p, n);
        if (w > 0) {
            p += w;
            n -= (size_t)w;
            stalls = 0;
            continue;
        }
        if (w < 0 && errno == EINTR)
            continue;
        if (w < 0 && errno != EAGAIN && errno != ENOMEM && errno != ENOSPC)
            return -errno;
        /* Decoder queue full: wait a little, as the stock player does. */
        if (++stalls > 500)
            return -EIO;
        usleep(2000);
    }
    return 0;
}

static snd_pcm_sframes_t hc_transfer(snd_pcm_ioplug_t *io, const snd_pcm_channel_area_t *areas,
                                     snd_pcm_uframes_t offset, snd_pcm_uframes_t size)
{
    snd_pcm_hcauddec_t *hc = io->private_data;
    size_t bytes = size * 4;
    struct av_packet_header hdr;
    const uint8_t *src;
    int err;

    if (hc->fd < 0 && (err = hc_open_device(hc)) < 0)
        return err;
    if (hc->packet_cap < bytes + sizeof(hdr)) {
        uint8_t *p = realloc(hc->packet, bytes + sizeof(hdr));
        if (!p)
            return -ENOMEM;
        hc->packet = p;
        hc->packet_cap = bytes + sizeof(hdr);
    }
    hdr.pts = -1;
    hdr.dur = 0;
    hdr.size_and_flag = (uint32_t)bytes & 0x3fffffffu; /* ES data packet */
    hdr.video_rotate_mode = 0;
    hdr.video_mirror_mode = 0;
    memcpy(hc->packet, &hdr, sizeof(hdr));
    src = (const uint8_t *)areas->addr + (areas->first + areas->step * offset) / 8;
    memcpy(hc->packet + sizeof(hdr), src, bytes);
    err = write_all(hc->fd, hc->packet, bytes + sizeof(hdr));
    if (err < 0)
        return err;
    return (snd_pcm_sframes_t)size;
}

static snd_pcm_sframes_t hc_pointer(snd_pcm_ioplug_t *io)
{
    /* Writes are synchronous: everything handed to us is already queued by
     * the decoder.  With BOUNDARY_WA the pointer is unwrapped, so reporting
     * appl_ptr never looks like "no progress" after a whole buffer. */
    return (snd_pcm_sframes_t)io->appl_ptr;
}

static int hc_start(snd_pcm_ioplug_t *io)
{
    snd_pcm_hcauddec_t *hc = io->private_data;
    return hc_open_device(hc);
}

static int hc_stop(snd_pcm_ioplug_t *io)
{
    (void)io;
    return 0;
}

static int hc_prepare(snd_pcm_ioplug_t *io)
{
    snd_pcm_hcauddec_t *hc = io->private_data;
    return hc_open_device(hc);
}

static int hc_drain(snd_pcm_ioplug_t *io)
{
    (void)io;
    return 0;
}

static int hc_close(snd_pcm_ioplug_t *io)
{
    snd_pcm_hcauddec_t *hc = io->private_data;
    hc_close_device(hc);
    if (hc->poll_pipe[0] >= 0) {
        close(hc->poll_pipe[0]);
        close(hc->poll_pipe[1]);
    }
    free(hc->packet);
    free(hc->device);
    free(hc);
    return 0;
}

static const snd_pcm_ioplug_callback_t hc_callback = {
    .start = hc_start,
    .stop = hc_stop,
    .pointer = hc_pointer,
    .transfer = hc_transfer,
    .close = hc_close,
    .prepare = hc_prepare,
    .drain = hc_drain,
};

static int hc_set_constraints(snd_pcm_hcauddec_t *hc)
{
    static const unsigned access_list[] = { SND_PCM_ACCESS_RW_INTERLEAVED, SND_PCM_ACCESS_MMAP_INTERLEAVED };
    static const unsigned format_list[] = { SND_PCM_FORMAT_S16_LE };
    int err;

    if ((err = snd_pcm_ioplug_set_param_list(&hc->io, SND_PCM_IOPLUG_HW_ACCESS, 2, access_list)) < 0 ||
        (err = snd_pcm_ioplug_set_param_list(&hc->io, SND_PCM_IOPLUG_HW_FORMAT, 1, format_list)) < 0 ||
        (err = snd_pcm_ioplug_set_param_minmax(&hc->io, SND_PCM_IOPLUG_HW_CHANNELS, 2, 2)) < 0 ||
        (err = snd_pcm_ioplug_set_param_minmax(&hc->io, SND_PCM_IOPLUG_HW_RATE, hc->rate, hc->rate)) < 0 ||
        (err = snd_pcm_ioplug_set_param_minmax(&hc->io, SND_PCM_IOPLUG_HW_PERIOD_BYTES, 256, 32768)) < 0 ||
        (err = snd_pcm_ioplug_set_param_minmax(&hc->io, SND_PCM_IOPLUG_HW_PERIODS, 2, 64)) < 0 ||
        (err = snd_pcm_ioplug_set_param_minmax(&hc->io, SND_PCM_IOPLUG_HW_BUFFER_BYTES, 1024, 512 * 1024)) < 0)
        return err;
    return 0;
}

SND_PCM_PLUGIN_DEFINE_FUNC(hcauddec)
{
    snd_config_iterator_t i, next;
    const char *device = "/dev/auddec";
    long rate = 44100;
    snd_pcm_hcauddec_t *hc;
    int err;

    snd_config_for_each(i, next, conf) {
        snd_config_t *n = snd_config_iterator_entry(i);
        const char *id;
        if (snd_config_get_id(n, &id) < 0)
            continue;
        if (!strcmp(id, "comment") || !strcmp(id, "type") || !strcmp(id, "hint"))
            continue;
        if (!strcmp(id, "device")) {
            if (snd_config_get_string(n, &device) < 0) {
                SNDERR("Invalid type for %s", id);
                return -EINVAL;
            }
            continue;
        }
        if (!strcmp(id, "rate")) {
            if (snd_config_get_integer(n, &rate) < 0 || rate < 8000 || rate > 96000) {
                SNDERR("Invalid rate");
                return -EINVAL;
            }
            continue;
        }
        SNDERR("Unknown field %s", id);
        return -EINVAL;
    }
    if (stream != SND_PCM_STREAM_PLAYBACK) {
        SNDERR("hcauddec is playback only");
        return -EINVAL;
    }

    hc = calloc(1, sizeof(*hc));
    if (!hc)
        return -ENOMEM;
    hc->fd = -1;
    hc->poll_pipe[0] = hc->poll_pipe[1] = -1;
    hc->rate = (unsigned)rate;
    hc->device = strdup(device);
    if (!hc->device) {
        free(hc);
        return -ENOMEM;
    }
    hc->io.version = SND_PCM_IOPLUG_VERSION;
    hc->io.name = "HiChip HC16xx auddec";
    hc->io.callback = &hc_callback;
    hc->io.private_data = hc;
    hc->io.mmap_rw = 0;
    hc->io.flags = SND_PCM_IOPLUG_FLAG_BOUNDARY_WA;
    /* Writes are synchronous, so the device is always "ready"; without a
     * poll fd alsa-lib would poll fd 0 and block forever in waits/drain. */
    if (pipe(hc->poll_pipe) < 0) {
        free(hc->device);
        free(hc);
        return -errno;
    }
    fcntl(hc->poll_pipe[0], F_SETFD, FD_CLOEXEC);
    fcntl(hc->poll_pipe[1], F_SETFD, FD_CLOEXEC);
    hc->io.poll_fd = hc->poll_pipe[1];
    hc->io.poll_events = POLLOUT;

    err = snd_pcm_ioplug_create(&hc->io, name, stream, mode);
    if (err < 0) {
        free(hc->device);
        free(hc);
        return err;
    }
    err = hc_set_constraints(hc);
    if (err < 0) {
        snd_pcm_ioplug_delete(&hc->io);
        return err;
    }
    *pcmp = hc->io.pcm;
    return 0;
}

SND_PCM_PLUGIN_SYMBOL(hcauddec);
