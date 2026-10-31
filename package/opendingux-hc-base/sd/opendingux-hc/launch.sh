#!/bin/sh
# OpenDingux-HC boot launcher.
#
# Runs in the vendor initramfs environment (stock BusyBox, root, single
# shell), copied to /tmp by cubegm/icube.sh so the card can be unmounted
# later.  It mounts the OpenDingux userland image from the SD card, prepares
# the chroot and starts stage 2 (/usr/sbin/opendingux-hc-init) inside it.

SD=/mnt/sdcard
HCD=$SD/opendingux-hc
ROOT=/tmp/hcd
RUN=$ROOT/var/run/opendingux-hc

LOG=/tmp/opendingux-hc-boot.log

# Log to RAM; files kept open on the card would block the clean unmount at
# shutdown.  savelog copies the log to the card at checkpoints.
exec >"$LOG" 2>&1
echo $$ > /tmp/opendingux-hc-launch.pid

log() { echo "[$(cut -d' ' -f1 /proc/uptime)] $*"; }

savelog() {
	mkdir -p "$HCD/log"
	cp "$LOG" "$HCD/log/boot.log"
	sync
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

log "OpenDingux-HC launcher starting"
cat /proc/version
grep -E 'MemTotal|SwapTotal' /proc/meminfo
cat /proc/device-tree/board/label 2>/dev/null; echo

HCFB_SCALE=aspect HCFB_SCALER=sw HCFB_BPP=32 HCFB_ROTATE= HCFB_PANEL= ODHC_SWAP=auto
[ -f "$HCD/config.txt" ] && . "$HCD/config.txt"

# 128MB boards only leave ~42MB to Linux: use the swap file there.
mem=$(awk '/^MemTotal/ {print $2}' /proc/meminfo)
swap=$(awk '/^SwapTotal/ {print $2}' /proc/meminfo)
if [ "$ODHC_SWAP" = on ] || { [ "$ODHC_SWAP" = auto ] && [ "${mem:-0}" -lt 100000 ]; }; then
	if [ "${swap:-0}" -eq 0 ]; then
		if [ ! -f "$SD/cubegm/pagefile.sys" ]; then
			log "creating swap file"
			dd if=/dev/zero of="$SD/cubegm/pagefile.sys" bs=1048576 count=128
			mkswap "$SD/cubegm/pagefile.sys"
		fi
		swapon "$SD/cubegm/pagefile.sys" && log "swap enabled"
	fi
fi

# cubevol (vendor) publishes buttons/volume/battery; the SD rootfs inittab
# starts it with respawn once init re-reads its configuration.
init -q
i=0
while [ ! -e /tmp/joy_key ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
[ -e /tmp/joy_key ] || { log "cubevol did not start, launching it directly"; /bin/sh "$HCD/vendor/cubevol.sh" >/dev/null 2>&1 & sleep 1; }
[ -e /tmp/joy_key ] || touch /tmp/joy_key

[ -c /dev/fuse ] || mknod /dev/fuse c 10 229

log "mounting system image"
mkdir -p "$ROOT"
mount -o loop,ro "$HCD/rootfs.ext4" "$ROOT" || fail "cannot mount rootfs.ext4"
mount -t proc proc "$ROOT/proc"
mount --bind /sys "$ROOT/sys"
mount --bind /dev "$ROOT/dev"
mount -t devpts -o gid=5,mode=620,ptmxmode=0666 devpts "$ROOT/dev/pts" 2>/dev/null
mount -t tmpfs -o mode=1777 tmpfs "$ROOT/dev/shm"
mount -t tmpfs -o mode=0755,size=16m tmpfs "$ROOT/var"
mkdir -p "$RUN" "$ROOT/var/tmp" "$ROOT/var/log" "$ROOT/var/lib" "$ROOT/var/cache" "$ROOT/var/lock"
chmod 1777 "$ROOT/var/tmp"
# ftok() needs the very inode cubevol used, so bind it rather than copy it.
: > "$ROOT/var/tmp/joy_key"
mount --bind /tmp/joy_key "$ROOT/var/tmp/joy_key"
mount -t tmpfs -o mode=0755,size=64k tmpfs "$ROOT/media"
mkdir -p "$ROOT/media/data" "$ROOT/media/sdcard"
mount -t tmpfs -o mode=1777,size=64k tmpfs "$ROOT/mnt"

log "mounting data image"
if [ ! -f "$HCD/data.ext4" ]; then
	fail "data.ext4 missing"
fi
loop=$(losetup -f)
losetup "$loop" "$HCD/data.ext4" || fail "losetup data.ext4"
chroot "$ROOT" /sbin/e2fsck -p "$loop"
log "e2fsck rc=$?"
mount -t ext4 -o noatime "$loop" "$ROOT/media/data" || fail "cannot mount data.ext4"
echo "$loop" > "$RUN/data.loop"
mount --bind "$SD" "$ROOT/media/sdcard"

cat > "$RUN/device.env" <<EOF
export HCFB_SCALE='$HCFB_SCALE'
export HCFB_SCALER='$HCFB_SCALER'
export HCFB_BPP='$HCFB_BPP'
${HCFB_ROTATE:+export HCFB_ROTATE='$HCFB_ROTATE'}
${HCFB_PANEL:+export HCFB_PANEL='$HCFB_PANEL'}
export ODHC_BOARD='$(cat /proc/device-tree/board/label 2>/dev/null)'
export ODHC_MEMTOTAL='$mem'
EOF

log "starting stage 2"
savelog
chroot "$ROOT" /usr/sbin/opendingux-hc-init
log "stage 2 exited with $?"
