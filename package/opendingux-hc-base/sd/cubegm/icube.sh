#!/bin/sh
# OpenDingux-HC boot hook.  The vendor initramfs (S99app) runs this file once the
# SD card is mounted on /mnt/sdcard; it also checks that cubegm/icube exists.
#
# Only the 54-applet initramfs BusyBox is available here (the stock card
# overlays /bin with a full one), so install the stock full BusyBox into
# RAM first, using nothing but cat/mkdir/sh.
V=/mnt/sdcard/opendingux-hc/vendor
L=/mnt/sdcard/opendingux-hc/log
mkdir -p $L
read up idle < /proc/uptime
{ echo "hook reached at ${up}s"; grep -E 'MemTotal|SwapTotal' /proc/meminfo; } > $L/hook.txt
sync

[ -e /lib/libresolv.so.2 ] || cat $V/lib/libresolv.so.2 > /lib/libresolv.so.2
mkdir -p /tmp/bin
cat $V/busybox > /tmp/bin/busybox
$V/busybox chmod 0755 /tmp/bin/busybox
/tmp/bin/busybox --install -s /tmp/bin 2>>$L/hook.txt
export PATH=/tmp/bin:$PATH
echo "busybox: $(busybox 2>&1 | head -1)" >> $L/hook.txt
sync

cp /mnt/sdcard/opendingux-hc/launch.sh /tmp/opendingux-hc-launch.sh 2>>$L/hook.txt &&
	exec /bin/sh /tmp/opendingux-hc-launch.sh
echo "launch.sh missing" >> $L/hook.txt
sync
