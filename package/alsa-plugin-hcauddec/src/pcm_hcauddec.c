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

/* struct audio_config is 632 bytes in the 2025 firmware (R36SX, GB350,
 * SF3500, ...) and 624 bytes in older ones (SF3000); same field offsets. */
#define AUDDEC_INIT        0x82780301ul
#define AUDDEC_INIT_624    0x82700301ul
#define AUDDEC_START       0x20000304ul
#define AUDDEC_CHECK_EOS   _IOR(3, 8, int)
/* Decoder input fill level in percent; driver.so drops frames above 90. */
#define AUDDEC_GET_BUFFERING _IOR(21, 2, int)
#define BUFFERING_MAX      90
#define RECORD_FRAMES      1024  /* ~23 ms per record */
#define AUDDEC_CONFIG_SIZE 0x278
#define CODEC_PCM_S16LE    0x10000u

/* /dev/sndC0i2so (hcuapi/snd.h) */
#define SND_DEVICE           "/dev/sndC0i2so"
#define SND_IOCTL_SET_VOLUME _IOW(8, 11, uint8_t)
#define SND_IOCTL_GET_VOLUME _IOR(8, 12, uint8_t)
#define SND_IOCTL_SET_MUTE   _IO(8, 15)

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
} snd_pcm_hcauddec_t;

static void put_u32(uint8_t *d, uint32_t v)
{
    d[0] = (uint8_t)v;
    d[1] = (uint8_t)(v >> 8);
    d[2] = (uint8_t)(v >> 16);
    d[3] = (uint8_t)(v >> 24);
}

/*
 * The I2S output stays muted until someone unmutes it; the stock launcher's
 * sound_driver_init() re-applies the volume and clears the mute after
 * setting up the decoder.  The volume itself belongs to cubevol (volume
 * keys), so keep its current value.
 */
static void hc_unmute_output(void)
{
    uint8_t vol;
    int fd = open(SND_DEVICE, O_WRONLY | O_CLOEXEC);
    if (fd < 0)
        return;
    if (ioctl(fd, SND_IOCTL_GET_VOLUME, &vol) == 0)
        ioctl(fd, SND_IOCTL_SET_VOLUME, &vol);
    ioctl(fd, SND_IOCTL_SET_MUTE, 0);
    close(fd);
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
    if ((ioctl(hc->fd, AUDDEC_INIT, cfg) < 0 && ioctl(hc->fd, AUDDEC_INIT_624, cfg) < 0) ||
        ioctl(hc->fd, AUDDEC_START, 0) < 0) {
        int err = -errno;
        close(hc->fd);
        hc->fd = -1;
        return err ? err : -EIO;
    }
    hc_unmute_output();
    return 0;
}

static void hc_close_device(snd_pcm_hcauddec_t *hc)
{
    if (hc->fd >= 0)
        close(hc->fd);
    hc->fd = -1;
}

/*
 * The decoder takes one record per write(): the 16-byte header and the PCM
 * payload are written separately, and a short write is retried with the
 * whole record after 20 ms, exactly like pcm_decode() in driver.so.
 */
static int write_record(int fd, const void *p, size_t n)
{
    unsigned tries = 0;
    for (;;) {
        ssize_t w = write(fd, p, n);
        if (w == (ssize_t)n)
            return 0;
        if (w < 0 && errno != EINTR && errno != EAGAIN && errno != ENOMEM && errno != ENOSPC)
            return -errno;
        if (++tries > 250)  /* ~5 s without progress */
            return -EIO;
        usleep(20000);
    }
}

/*
 * The decoder only holds a short queue and silently drops what does not fit,
 * so wait while it is fuller than driver.so allows before every record.
 * This also paces the stream in real time for the application.
 */
static void wait_for_room(int fd)
{
    int pct, i;
    for (i = 0; i < 500; i++) {  /* give up after ~1 s */
        if (ioctl(fd, AUDDEC_GET_BUFFERING, &pct) < 0 || pct <= BUFFERING_MAX)
            return;
        usleep(2000);
    }
}

static snd_pcm_sframes_t hc_transfer(snd_pcm_ioplug_t *io, const snd_pcm_channel_area_t *areas,
                                     snd_pcm_uframes_t offset, snd_pcm_uframes_t size)
{
    snd_pcm_hcauddec_t *hc = io->private_data;
    const uint8_t *src = (const uint8_t *)areas->addr + (areas->first + areas->step * offset) / 8;
    snd_pcm_uframes_t done = 0;
    int err;

    if (hc->fd < 0 && (err = hc_open_device(hc)) < 0)
        return err;
    while (done < size) {
        snd_pcm_uframes_t n = size - done > RECORD_FRAMES ? RECORD_FRAMES : size - done;
        struct av_packet_header hdr;

        memset(&hdr, 0, sizeof(hdr));
        hdr.pts = -1;
        hdr.size_and_flag = (uint32_t)(n * 4) & 0x3fffffffu; /* ES data packet */
        wait_for_room(hc->fd);
        if ((err = write_record(hc->fd, &hdr, sizeof(hdr))) < 0 ||
            (err = write_record(hc->fd, src + done * 4, n * 4)) < 0)
            return done ? (snd_pcm_sframes_t)done : err;
        done += n;
    }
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

/*
 * Everything written is queued in the decoder (several seconds fit), so
 * wait for it to be played before the stream is closed: closing releases
 * the decoder and drops what is still queued.  Same as pcm_decode_eos().
 */
static int hc_drain(snd_pcm_ioplug_t *io)
{
    snd_pcm_hcauddec_t *hc = io->private_data;
    struct av_packet_header hdr;
    int i, eos = 0;

    if (hc->fd < 0)
        return 0;
    memset(&hdr, 0, sizeof(hdr));
    hdr.size_and_flag = 0x80000000u; /* EOS packet */
    if (write_record(hc->fd, &hdr, sizeof(hdr)) < 0)
        return 0;
    for (i = 0; i < 200 && !eos; i++) { /* up to 10 s */
        if (ioctl(hc->fd, AUDDEC_CHECK_EOS, &eos) < 0)
            break;
        if (!eos)
            usleep(50000);
    }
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
