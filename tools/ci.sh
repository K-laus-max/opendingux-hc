#!/bin/sh
# Staged build for CI (a GitHub job may run for at most 6 h):
#   tools/ci.sh base          toolchain and system without libretro cores -> base.tar.zst
#   tools/ci.sh cores I N     shard I (0-based) of N of the cores on top of base -> cores-I.tar
#   tools/ci.sh final         base + all cores-*.tar -> rootfs and SD zips (output/images)
# Every stage must run at the same checkout path (Buildroot output is not relocatable).
set -e
TOP=$(cd "$(dirname "$0")/.." && pwd)
OD_REPO=https://github.com/OpenDingux/buildroot.git
OD_COMMIT=$(sed -n 's/^OD_COMMIT=//p' "$TOP/build.sh")
BR=$TOP/buildroot
O=$TOP/output/build
export BR2_DL_DIR=${BR2_DL_DIR:-$TOP/dl}
DEFCONFIG=$TOP/configs/opendingux_hc_defconfig

fetch_buildroot() {
	[ -f "$BR/Makefile" ] && return
	git init -q "$BR"
	git -C "$BR" fetch -q --depth 1 "$OD_REPO" "$OD_COMMIT"
	git -C "$BR" checkout -q FETCH_HEAD
}

# Package names of all libretro cores in the defconfig.
cores() {
	sed -n 's/^BR2_PACKAGE_\(LIBRETRO_[A-Z0-9_]*\)=y$/\1/p' "$DEFCONFIG" | grep -v '^LIBRETRO_CORE_INFO$' |
		tr 'A-Z_' 'a-z-' | sort
}

# defconfig without cores, plus the given core packages.
configure() {
	cfg=$O/ci_defconfig
	mkdir -p "$O"
	grep -v '^BR2_PACKAGE_LIBRETRO_' "$DEFCONFIG" > "$cfg"
	echo BR2_PACKAGE_LIBRETRO_CORE_INFO=y >> "$cfg"
	for p in "$@"; do
		echo "BR2_PACKAGE_$(echo "$p" | tr 'a-z-' 'A-Z_')=y" >> "$cfg"
	done
	make -C "$BR" O="$O" BR2_EXTERNAL="board/opendingux:$TOP" BR2_DEFCONFIG="$cfg" defconfig >/dev/null
}

case "$1" in
base)
	fetch_buildroot
	configure
	make -C "$BR" O="$O"
	# Keep what later stages need: host tools, sysroot, target tree and the
	# per-package stamps/file lists (so nothing is rebuilt), not the sources.
	find "$O/build" -mindepth 2 -maxdepth 2 ! -name '.*' ! -path "$O/build/buildroot-config/*" \
		-exec rm -rf {} +
	rm -rf "$O/images"
	tar -C "$TOP" -cf - output | zstd -T0 -10 -o "$TOP/base.tar.zst"
	;;
cores)
	i=$2 n=$3
	fetch_buildroot
	mine=$(cores | awk -v i="$i" -v n="$n" '(NR - 1) % n == i')
	configure $mine
	ls "$O/target/usr/lib/libretro" 2>/dev/null > "$O/before.txt" || : > "$O/before.txt"
	failed=
	for p in $mine; do
		echo "::group::$p"
		make -C "$BR" O="$O" "$p" || failed="$failed $p"
		echo "::endgroup::"
	done
	(cd "$O/target/usr/lib/libretro" && ls | grep -vxF -f "$O/before.txt" | tar -cf "$TOP/cores-$i.tar" -T -)
	tar -tf "$TOP/cores-$i.tar"
	[ -z "$failed" ] || { echo "failed:$failed"; exit 1; }
	;;
final)
	fetch_buildroot
	configure
	for t in "$TOP"/cores-*.tar; do
		tar -C "$O/target/usr/lib/libretro" -xf "$t"
	done
	echo "$(ls "$O/target/usr/lib/libretro" | wc -l) cores"
	make -C "$BR" O="$O"
	python3 "$TOP/tools/mksd.py" --target-dir "$O/target" --rootfs "$O/images/rootfs.squashfs" \
		--vendor "$TOP/vendor" --out "$TOP/output/images"
	;;
*)
	sed -n '2,6p' "$0" >&2
	exit 2
	;;
esac
