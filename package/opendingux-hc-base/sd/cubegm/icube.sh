#!/bin/sh
# OpenDingux-HC boot hook.  The vendor initramfs (S99app) runs this file once the
# SD card is mounted on /mnt/sdcard; it also checks that cubegm/icube exists.
L=/mnt/sdcard/opendingux-hc/log
mkdir -p $L
{ echo "hook reached at $(cut -d' ' -f1 /proc/uptime)s"; grep -E 'MemTotal|SwapTotal' /proc/meminfo; } > $L/hook.txt
sync
export LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/mnt/sdcard/cubegm/lib:/mnt/sdcard/cubegm/usr/lib
cp /mnt/sdcard/opendingux-hc/launch.sh /tmp/opendingux-hc-launch.sh 2>>$L/hook.txt &&
	exec /bin/sh /tmp/opendingux-hc-launch.sh
echo "launch.sh missing" >> $L/hook.txt
sync
# Launcher missing: fall back to the stock UI when it is still on the card.
[ -x /mnt/sdcard/cubegm/icube.stock ] && /mnt/sdcard/cubegm/icube.stock &
init -q
