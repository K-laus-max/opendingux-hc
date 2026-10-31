#!/bin/sh
# OpenDingux-HC post-build: adjust the OpenDingux target tree for HiChip units.
set -e
TARGET_DIR=$1
[ -d "$TARGET_DIR/usr" ] || { echo "post-build: bad TARGET_DIR '$TARGET_DIR'" >&2; exit 1; }

# Safe subset of board/opendingux/gcw0/cleanup-rootfs.sh (whose DRI section
# deletes files in the current directory when mesa is not built).
for i in ar as ld ld.bfd nm objcopy ranlib strip; do
	rm -f "$TARGET_DIR/usr/bin/$i"
done
rm -rf "$TARGET_DIR/usr/mipsel-gcw0-linux-uclibc" "$TARGET_DIR/usr/share/locale"
rm -f "$TARGET_DIR"/etc/udev/hwdb.d/20-pci-*.hwdb "$TARGET_DIR"/etc/udev/hwdb.d/20-sdio-*.hwdb \
	"$TARGET_DIR/etc/udev/hwdb.d/20-OUI.hwdb" "$TARGET_DIR/etc/udev/hwdb.d/20-acpi-vendor.hwdb"

mkdir -p "$TARGET_DIR/etc/opendingux-hc/init.d" "$TARGET_DIR/opk"

cat > "$TARGET_DIR/etc/os-release" <<OSR
NAME="OpenDingux-HC"
ID=opendingux-hc
PRETTY_NAME="OpenDingux-HC (OpenDingux userland for HiChip HC16xx)"
HOME_URL="https://github.com/OpenDingux"
OSR

# The squashfuse fallback in opkrun mounts as root with allow_other.
if [ -f "$TARGET_DIR/etc/fuse.conf" ]; then
	grep -q '^user_allow_other' "$TARGET_DIR/etc/fuse.conf" ||
		echo user_allow_other >> "$TARGET_DIR/etc/fuse.conf"
else
	echo user_allow_other > "$TARGET_DIR/etc/fuse.conf"
fi

# The HC16xx CPU is a MIPS 74Kc: refuse images containing Ingenic XBurst-only
# instructions (as produced by the OpenDingux gcc/binutils patches).
python3 "$(dirname "$0")/../../tools/scan_ingenic.py" "$TARGET_DIR" >&2
