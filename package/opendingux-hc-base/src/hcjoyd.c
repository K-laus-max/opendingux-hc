/*
 * hcjoyd - publish a USB/2.4 GHz pad as the HC16xx joy_key bit mask.
 *
 * Handhelds get their buttons from the vendor cubevol daemon (SysV shm keyed
 * by ftok("/tmp/joy_key", 'a')).  HDMI sticks have no cubevol; this reads the
 * first /dev/input/js* pad and publishes the same mask, so SDL (hcfb), hckeyd
 * and odhc-diag work unchanged.  Pads are picked up when plugged in later.
 *
 * Button numbers come from ODHC_JS_MAP ("a=1 b=2 ... start=9"); axes 0/1
 * and hat axes 4-7 drive the D-pad, axes 2/3 count as the right stick (R3
 * stays a button).
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#include <errno.h>
#include <fcntl.h>
#include <linux/joystick.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ipc.h>
#include <sys/shm.h>
#include <sys/stat.h>
#include <unistd.h>

static const struct { const char *name; uint32_t bit; } names[] = {
    { "select", 0x00001 }, { "l3", 0x00002 }, { "r3", 0x00004 }, { "start", 0x00008 },
    { "up", 0x00010 }, { "right", 0x00020 }, { "down", 0x00040 }, { "left", 0x00080 },
    { "l2", 0x00100 }, { "r2", 0x00200 }, { "l", 0x00400 }, { "r", 0x00800 },
    { "x", 0x01000 }, { "a", 0x02000 }, { "b", 0x04000 }, { "y", 0x08000 },
    { "fn", 0x10000 },
};
#define UP 0x10u
#define RIGHT 0x20u
#define DOWN 0x40u
#define LEFT 0x80u
#define NBTN 32
#define DEADZONE 16384

static uint32_t btnmap[NBTN];

static void parse_map(const char *s)
{
    static const char *def = "a=1 b=2 x=0 y=3 l=4 r=5 l2=6 r2=7 select=8 start=9 l3=10 r3=11";
    char buf[512], *tok, *save = NULL;
    size_t i;

    memset(btnmap, 0, sizeof(btnmap));
    snprintf(buf, sizeof(buf), "%s", s && *s ? s : def);
    for (tok = strtok_r(buf, " \t,", &save); tok; tok = strtok_r(NULL, " \t,", &save)) {
        char *eq = strchr(tok, '=');
        int n;
        if (!eq)
            continue;
        *eq = 0;
        n = atoi(eq + 1);
        if (n < 0 || n >= NBTN)
            continue;
        for (i = 0; i < sizeof(names) / sizeof(names[0]); i++)
            if (!strcmp(tok, names[i].name))
                btnmap[n] |= names[i].bit;
    }
}

static int open_pad(void)
{
    char path[32];
    int i, fd;
    for (i = 0; i < 4; i++) {
        snprintf(path, sizeof(path), "/dev/input/js%d", i);
        fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd >= 0) {
            fprintf(stderr, "hcjoyd: using %s\n", path);
            return fd;
        }
    }
    return -1;
}

int main(void)
{
    volatile uint32_t *mask;
    uint32_t buttons = 0, axes = 0;
    int16_t axis[8] = { 0 };
    key_t key;
    int id, fd = -1;

    parse_map(getenv("ODHC_JS_MAP"));
    /* ftok() needs an existing inode: the launcher binds /tmp/joy_key. */
    if (access("/tmp/joy_key", F_OK) != 0)
        close(open("/tmp/joy_key", O_CREAT | O_WRONLY, 0644));
    key = ftok("/tmp/joy_key", 'a');
    if (key == (key_t)-1 || (id = shmget(key, sizeof(uint32_t), IPC_CREAT | 0666)) < 0) {
        perror("hcjoyd: shm");
        return 1;
    }
    mask = shmat(id, NULL, 0);
    if (mask == (void *)-1) {
        perror("hcjoyd: shmat");
        return 1;
    }
    *mask = 0;

    for (;;) {
        struct js_event ev;
        struct pollfd p;

        if (fd < 0) {
            fd = open_pad();
            if (fd < 0) {
                sleep(1);
                continue;
            }
            buttons = axes = 0;
            memset(axis, 0, sizeof(axis));
        }
        p.fd = fd;
        p.events = POLLIN;
        if (poll(&p, 1, -1) < 0 && errno != EINTR)
            break;
        for (;;) {
            ssize_t n = read(fd, &ev, sizeof(ev));
            if (n != sizeof(ev)) {
                if (n < 0 && errno == EAGAIN)
                    break;
                /* unplugged */
                close(fd);
                fd = -1;
                buttons = axes = 0;
                break;
            }
            ev.type &= ~JS_EVENT_INIT;
            if (ev.type == JS_EVENT_BUTTON && ev.number < NBTN) {
                if (ev.value)
                    buttons |= btnmap[ev.number];
                else
                    buttons &= ~btnmap[ev.number];
            } else if (ev.type == JS_EVENT_AXIS && ev.number < 8) {
                axis[ev.number] = ev.value;
                axes = 0;
                /* left stick (0/1) and hats (4/5, 6/7) -> D-pad */
                if (axis[0] < -DEADZONE || axis[4] < -DEADZONE || axis[6] < -DEADZONE)
                    axes |= LEFT;
                if (axis[0] > DEADZONE || axis[4] > DEADZONE || axis[6] > DEADZONE)
                    axes |= RIGHT;
                if (axis[1] < -DEADZONE || axis[5] < -DEADZONE || axis[7] < -DEADZONE)
                    axes |= UP;
                if (axis[1] > DEADZONE || axis[5] > DEADZONE || axis[7] > DEADZONE)
                    axes |= DOWN;
            }
        }
        *mask = buttons | axes;
    }
    return 1;
}
