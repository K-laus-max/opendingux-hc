#!/bin/sh
# OpenDingux-HC shutdown helper, run by /etc/init.d/rcK (SD rootfs) before the
# vendor init unmounts everything: stop the chroot and release its images so
# the FAT card is left clean.
export PATH=/tmp/bin:$PATH   # full BusyBox installed by cubegm/icube.sh
ROOT=/tmp/hcd
HCD=/mnt/sdcard/opendingux-hc
grep -q " $ROOT " /proc/mounts || exit 0

# The launcher waits on stage 2; stop it first so nothing respawns.
[ -f /tmp/opendingux-hc-launch.pid ] && kill -TERM "$(cat /tmp/opendingux-hc-launch.pid)" 2>/dev/null

in_chroot() {
	for p in /proc/[0-9]*; do
		[ "$(readlink "$p/root" 2>/dev/null)" = "$ROOT" ] && echo "${p#/proc/}"
	done
}

pids=$(in_chroot)
[ -n "$pids" ] && kill -TERM $pids 2>/dev/null
i=0
while [ -n "$(in_chroot)" ] && [ $i -lt 20 ]; do sleep 0.1; i=$((i + 1)); done
pids=$(in_chroot)
[ -n "$pids" ] && kill -KILL $pids 2>/dev/null

# Keep the logs of this session on the card.
if [ -d "$HCD/log" ]; then
	cat /tmp/opendingux-hc-boot.log > "$HCD/log/boot.log" 2>/dev/null
fi
sync

loop=$(cat "$ROOT/var/run/opendingux-hc/data.loop" 2>/dev/null)
awk -v r="$ROOT" '$2 == r || index($2, r "/") == 1 { print $2 }' /proc/mounts | sort -r |
while read -r m; do
	umount "$m" 2>/dev/null || umount -l "$m"
done
[ -n "$loop" ] && losetup -d "$loop" 2>/dev/null
rloop=$(cat /tmp/opendingux-hc-root.loop 2>/dev/null)
[ -n "$rloop" ] && losetup -d "$rloop" 2>/dev/null
sync
