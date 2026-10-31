/*
 * hckeyd - global hotkeys for OpenDingux-HC on HiChip HC16xx handhelds.
 *
 * The built-in buttons only exist as a bit mask published by the vendor
 * cubevol daemon (SysV shm keyed by ftok("/tmp/joy_key", 'a')), so the
 * OpenDingux power-switch daemon cannot see them.  This replaces it:
 *
 *   FN + START            terminate the running application (back to GMenu2X)
 *   FN + SELECT + START   (held 2 s) power off
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ipc.h>
#include <sys/shm.h>
#include <time.h>
#include <unistd.h>

#define KEY_SELECT 0x00000001u
#define KEY_START  0x00000008u
#define KEY_FN     0x00010000u

#define PIDFILE "/var/run/opendingux-hc/frontend.pid"

static const volatile uint32_t *attach(void)
{
    key_t key = ftok("/tmp/joy_key", 'a');
    int id;
    void *p;

    if (key == (key_t)-1)
        return NULL;
    id = shmget(key, sizeof(uint32_t), 0);
    if (id < 0)
        return NULL;
    p = shmat(id, NULL, SHM_RDONLY);
    return p == (void *)-1 ? NULL : (const volatile uint32_t *)p;
}

static long now_ms(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

/* The frontend runs in its own session; an app exec'd by GMenu2X keeps the
 * same process group, so signalling the group reaches the whole app. */
static void kill_frontend(void)
{
    FILE *f = fopen(PIDFILE, "r");
    int pid = 0, i;

    if (!f)
        return;
    if (fscanf(f, "%d", &pid) != 1)
        pid = 0;
    fclose(f);
    if (pid <= 1)
        return;
    if (kill(-pid, SIGTERM) < 0)
        kill(pid, SIGTERM);
    for (i = 0; i < 30; i++) {
        usleep(100000);
        if (kill(pid, 0) < 0)
            return;
    }
    if (kill(-pid, SIGKILL) < 0)
        kill(pid, SIGKILL);
}

int main(void)
{
    const volatile uint32_t *keys = NULL;
    uint32_t prev = 0;
    long combo_since = 0;

    signal(SIGCHLD, SIG_IGN);
    for (;;) {
        uint32_t k;

        if (!keys) {
            keys = attach();
            if (!keys) {
                sleep(1);
                continue;
            }
        }
        k = *keys;

        if ((k & (KEY_FN | KEY_SELECT | KEY_START)) == (KEY_FN | KEY_SELECT | KEY_START)) {
            if (!combo_since)
                combo_since = now_ms();
            else if (now_ms() - combo_since > 2000) {
                execl("/usr/bin/odhc-poweroff", "odhc-poweroff", (char *)NULL);
                combo_since = 0;
            }
        } else {
            combo_since = 0;
            if ((k & KEY_FN) && (k & KEY_START) && !(prev & KEY_START) && !(k & KEY_SELECT))
                kill_frontend();
        }
        prev = k;
        usleep(30000);
    }
    return 0;
}
