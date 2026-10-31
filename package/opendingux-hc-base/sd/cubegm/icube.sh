#!/bin/sh
# OpenDingux-HC boot hook.  The vendor initramfs (S99app) runs this file once the
# SD card is mounted on /mnt/sdcard; it also checks that cubegm/icube exists.
export LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/mnt/sdcard/cubegm/lib:/mnt/sdcard/cubegm/usr/lib
cp /mnt/sdcard/opendingux-hc/launch.sh /tmp/opendingux-hc-launch.sh 2>/dev/null &&
	exec /bin/sh /tmp/opendingux-hc-launch.sh
# Launcher missing: fall back to the stock UI when it is still on the card.
[ -x /mnt/sdcard/cubegm/icube.stock ] && /mnt/sdcard/cubegm/icube.stock &
init -q
