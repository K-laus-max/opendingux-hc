#!/bin/sh
# Build OpenDingux-HC: the userland image and SD card files for every device.
#   ./build.sh [mksd.py options] [device ...]
# Needs a Debian 12 like host (see docker/Dockerfile).
set -e
TOP=$(cd "$(dirname "$0")" && pwd)
OD_REPO=https://github.com/OpenDingux/buildroot.git
OD_COMMIT=98ce2f08d1ca54d8916b47f37ee866d1d0a0d4e0
BR=${BR:-$TOP/buildroot}
OUT=${OUT:-$TOP/output}
export BR2_DL_DIR=${BR2_DL_DIR:-$TOP/dl}

if [ ! -f "$BR/Makefile" ]; then
	git init -q "$BR"
	git -C "$BR" fetch -q --depth 1 "$OD_REPO" "$OD_COMMIT"
	git -C "$BR" checkout -q FETCH_HEAD
fi
make -C "$BR" O="$OUT/build" BR2_EXTERNAL="board/opendingux:$TOP" opendingux_hc_defconfig
make -C "$BR" O="$OUT/build"
python3 "$TOP/tools/mksd.py" --target-dir "$OUT/build/target" \
	--rootfs "$OUT/build/images/rootfs.squashfs" --vendor "$TOP/vendor" --out "$OUT/images" "$@"
