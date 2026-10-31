# OpenDingux-HC

> [!WARNING]
> This software is provided "as is", without warranty of any kind. Use it at your own risk.
> The authors are not liable for any damage or loss resulting from its use.
> All trademarks belong to their respective owners; this project is not affiliated with them.

OpenDingux userland for HiChip HC16xx (HCSEMI E3100/C3100, MIPS 74Kc) handhelds
such as the R36S V2.6(0712) clone, running on the stock kernel from the SD card.
Ships GMenu2X and RetroArch with libretro cores built for plain MIPS32r2.

This project is developed with [Claude](https://claude.ai) (Anthropic) via Claude Code:
the research, code and documentation are written by Claude under the maintainer's direction.

## Devices

| Device | Image | Panel | Hardware test |
|---|---|---|---|
| R36S V2.6(0712) / R36SX v2.6 | `r36s-v26` | 640x480 | works (128 MB board): GMenu2X, RetroArch (Gambatte) with sound and input |
| GB350 | `gb350` | 640x480 | not tested |
| M18 Pro | `m18-pro` | 640x480 | not tested |
| SF3000 | `sf3000` | 854x480, rotated | not tested |
| SF3000HD (no HDMI) | `sf3000hd-nohdmi` | 960x540, rotated | not tested |
| SF3500 | `sf3500` | 960x540, rotated | not tested |
| R36SX v2.7 / R36HD | `r36sx-v27-r36hd` | 640x480 | not tested, experimental (encrypted stock kernel, boots the v2.6 boot files) |
| SF3000 HD | `sf3000-hd` | 854x480, rotated | not tested, experimental (SF3500 kernel) |
| SF3100 | `sf3100` | 854x480, rotated | not tested, experimental (SF3500 kernel) |
| HDMI game stick M8 / SEGAM 066 EM (A3101, `cbA3100v31`) | `a3101-m8` | HDMI | not tested, experimental (R36SX v2.6 kernel; USB pad, map in `config.txt`) |
| HDMI game stick M15 Pro (A3101, `dbA5100v30`) | `a3101-m15pro` | HDMI | not tested, experimental (R36SX v2.6 kernel; USB pad, map in `config.txt`) |

Other devices with the same SoC may or may not work.

If it does not boot or something is wrong, please open an issue with:

- model name, mainboard marking (e.g. `R36S-V2.6(0712)`) and a photo of the board if possible
- when and where you bought it (shop / product page)
- what happens, and the files in `/opendingux-hc/log/` on the card
- the stock firmware: at least the `cubegm/` folder of the original SD card (no game ROMs)

## Install

Download `<device>.zip` from the Releases page, format a card as FAT32 (MBR, one partition), copy its contents
to it, put games in `/roms` and OpenDingux `.opk` files in `/apps`.

Quit the running app: FN+START, or hold SELECT+START for 2 s.
Power off: hold FN+SELECT+START or L+R+SELECT+START for 2 s.
Settings are in `/opendingux-hc/config.txt`, logs in `/opendingux-hc/log/`.
GMenu2X → settings → HC Diagnostics tests screen, buttons and audio.

Prebuilt OpenDingux binaries (OD toolchain since 2022) use Ingenic XBurst-only
instructions and do not run on these CPUs.

## Build

```sh
docker build -t opendingux-hc-build --build-arg UID=$(id -u) --build-arg GID=$(id -g) docker/
docker run --rm -v $PWD:/src -w /src opendingux-hc-build ./build.sh   # output/images/
```

`vendor/<device>/` holds the stock boot files (kernel, DTB, AVP firmware, logo),
the kernel's initramfs `/etc`, the `cubevol` daemon and the full BusyBox, extracted from stock
backups with `tools/extract_vendor.py`. They belong to their respective owners.

## Acknowledgements

- [OpenDingux](https://github.com/OpenDingux) and [Buildroot](https://buildroot.org)
- [RetroArch](https://github.com/libretro/RetroArch) and the [libretro](https://github.com/libretro) core authors
- [SDL](https://www.libsdl.org), [squashfuse](https://github.com/vasi/squashfuse)
- [Witali/r36sx_disasm](https://github.com/Witali/r36sx_disasm) – audio, input and bootloader analysis
- [tzubertowski/TreeFrogUI](https://github.com/tzubertowski/TreeFrogUI) – pcsx_rearmed lightrec fixes for this SoC, stock backups ([H.OS_stock_backup](https://github.com/tzubertowski/H.OS_stock_backup))
- [josepilas/LilSmokeOS](https://github.com/josepilas/LilSmokeOS), [ozkaoz/r36sx-hclinux](https://github.com/ozkaoz/r36sx-hclinux), [goph-R/SF3000-RE](https://github.com/goph-R/SF3000-RE)
- [handhelds.wiki R36S Clones](https://handhelds.wiki/R36S_Clones)

## License

Code written for this project: SDL drivers under the license of the SDL version
they patch (LGPL-2.1+ / Zlib), the ALSA plugin LGPL-2.1+, everything else GPL-2.0+.
