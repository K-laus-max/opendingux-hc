#!/bin/sh
# OpenDingux-HC boot launcher.
#
# Runs in the vendor initramfs environment (stock BusyBox, root, single
# shell), copied to /tmp by cubegm/icube.sh so the card can be unmounted
# later.  It mounts the OpenDingux userland image from the SD card, prepares
# the chroot and starts stage 2 (/usr/sbin/opendingux-hc-init) inside it.

export PATH=/tmp/bin:$PATH   # full BusyBox installed by cubegm/icube.sh
SD=/mnt/sdcard
HCD=$SD/opendingux-hc
ROOT=/tmp/hcd
RUN=$ROOT/var/run/opendingux-hc

LOG=/tmp/opendingux-hc-boot.log

# Log to RAM and copy the log to the card after every step (mark), so a
# hang or reset still leaves a trace; no file stays open on the card, which
# would block the clean unmount at shutdown.
exec >"$LOG" 2>&1
echo $$ > /tmp/opendingux-hc-launch.pid

log() { echo "[$(cut -d' ' -f1 /proc/uptime)] $*"; }

savelog() {
	mkdir -p "$HCD/log"
	cp "$LOG" "$HCD/log/boot.log"
	sync
}

mark() {
	log "$*"
	savelog
}

mkdir -p "$HCD/log"
[ -f "$HCD/log/boot.log" ] && mv -f "$HCD/log/boot.log" "$HCD/log/boot.prev.log"

fail() {
	log "FATAL: $*"
	dmesg > "$HCD/log/dmesg.log" 2>/dev/null
	savelog
	# Last resort: the vendor UI, if it was kept on the card.
	if [ -x "$SD/cubegm/icube.stock" ]; then
		"$SD/cubegm/icube.stock" &
		init -q
	fi
	exit 1
}

mark "OpenDingux-HC launcher starting"
cat /proc/version
grep -E 'MemTotal|SwapTotal' /proc/meminfo
cat /proc/device-tree/board/label 2>/dev/null; echo

HCFB_SCALE=aspect HCFB_SCALER=sw HCFB_BPP=32 HCFB_ROTATE= HCFB_PANEL= ODHC_SWAP=auto ODHC_JS_MAP=
[ -f "$HCD/config.txt" ] && . "$HCD/config.txt"

# cubevol (vendor) publishes buttons/volume/battery and services the
# hardware watchdog (30 s), so start it before anything slow.  The SD rootfs
# inittab respawns it once init re-reads its configuration.  Devices without
# cubevol (HDMI sticks with USB pads) get hcjoyd in stage 2 instead.
ODHC_INPUT=cubevol
if [ -x "$HCD/vendor/cubevol" ] || [ -f "$HCD/vendor/cubevol" ]; then
	mark "starting cubevol"
	init -q
	i=0
	while ! pidof cubevol >/dev/null && [ $i -lt 30 ]; do sleep 0.1; i=$((i + 1)); done
	if ! pidof cubevol >/dev/null; then
		log "init did not start cubevol, launching it directly"
		/bin/sh "$HCD/vendor/cubevol.sh" >"$HCD/log/cubevol.log" 2>&1 &
	fi
	i=0
	while [ ! -e /tmp/joy_key ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
	mark "cubevol: $(pidof cubevol || echo 'not running'), joy_key: $([ -e /tmp/joy_key ] && echo yes || echo no)"
else
	ODHC_INPUT=js
	mark "no cubevol: USB pad input (hcjoyd)"
fi
[ -e /tmp/joy_key ] || touch /tmp/joy_key

# 128MB boards only leave ~42MB to Linux: use the swap file there.  The R36
# initramfs already creates and enables cubegm/pagefile.sys on those boards.
mem=$(awk '/^MemTotal/ {print $2}' /proc/meminfo)
swap=$(awk '/^SwapTotal/ {print $2}' /proc/meminfo)
if [ "$ODHC_SWAP" = on ] || { [ "$ODHC_SWAP" = auto ] && [ "${mem:-0}" -lt 100000 ]; }; then
	if [ "${swap:-0}" -eq 0 ]; then
		if [ ! -f "$SD/cubegm/pagefile.sys" ]; then
			mark "creating swap file"
			fallocate -l 128M "$SD/cubegm/pagefile.sys" ||
				dd if=/dev/zero of="$SD/cubegm/pagefile.sys" bs=1048576 count=128
			mkswap "$SD/cubegm/pagefile.sys"
		fi
		swapon "$SD/cubegm/pagefile.sys" && log "swap enabled"
	fi
fi

mark "mounting system image"
# No loop/ext4/squashfs in the vendor kernel, but FUSE: mount the squashfs
# image with a static squashfuse_ll copied to RAM (the card must not hold a
# running binary at shutdown).
[ -c /dev/fuse ] || mknod /dev/fuse c 10 229
cp "$HCD/bin/squashfuse_ll" /tmp/bin/squashfuse_ll && chmod 0755 /tmp/bin/squashfuse_ll ||
	fail "squashfuse_ll missing"
mkdir -p "$ROOT"
squashfuse_ll -o allow_other,ro "$HCD/rootfs.squashfs" "$ROOT" || fail "cannot mount rootfs.squashfs"
[ -x "$ROOT/usr/sbin/opendingux-hc-init" ] || fail "rootfs.squashfs mounted but empty"
mount -t proc proc "$ROOT/proc"
mount --bind /sys "$ROOT/sys"
mount --bind /dev "$ROOT/dev"
mount -t devpts -o gid=5,mode=620,ptmxmode=0666 devpts "$ROOT/dev/pts" 2>/dev/null
mount -t tmpfs -o mode=1777 tmpfs "$ROOT/dev/shm"
mount -t tmpfs -o mode=0755,size=16m tmpfs "$ROOT/var"
mkdir -p "$RUN" "$ROOT/var/tmp" "$ROOT/var/log" "$ROOT/var/lib" "$ROOT/var/cache" "$ROOT/var/lock"
chmod 1777 "$ROOT/var/tmp"
# ftok() needs the very inode cubevol used, so bind it rather than copy it.
# On the R36S V2.6 cubevol's /tmp/joy_key is a directory.
if [ -d /tmp/joy_key ]; then
	mkdir -p "$ROOT/var/tmp/joy_key"
else
	: > "$ROOT/var/tmp/joy_key"
fi
mount --bind /tmp/joy_key "$ROOT/var/tmp/joy_key" || log "joy_key bind failed: input will not work"
mount -t tmpfs -o mode=0755,size=64k tmpfs "$ROOT/media"
mkdir -p "$ROOT/media/data" "$ROOT/media/sdcard"
mount -t tmpfs -o mode=1777,size=64k tmpfs "$ROOT/mnt"

mark "binding data directory"
mkdir -p "$HCD/data"
mount --bind "$HCD/data" "$ROOT/media/data" || fail "cannot bind data directory"
mount --bind "$SD" "$ROOT/media/sdcard"

cat > "$RUN/device.env" <<EOF
export HCFB_SCALE='$HCFB_SCALE'
export HCFB_SCALER='$HCFB_SCALER'
export HCFB_BPP='$HCFB_BPP'
${HCFB_ROTATE:+export HCFB_ROTATE='$HCFB_ROTATE'}
${HCFB_PANEL:+export HCFB_PANEL='$HCFB_PANEL'}
export ODHC_BOARD='$(cat /proc/device-tree/board/label 2>/dev/null)'
export ODHC_MEMTOTAL='$mem'
export ODHC_INPUT='$ODHC_INPUT'
${ODHC_JS_MAP:+export ODHC_JS_MAP='$ODHC_JS_MAP'}
EOF

mark "starting stage 2"
chroot "$ROOT" /usr/sbin/opendingux-hc-init
mark "stage 2 exited with $?"
