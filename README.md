# U1LAB USB Upgrade Language

Extra touchscreen languages for the **Snapmaker U1** from a USB stick, for the paxx12 Extended Firmware.
The factory languages stay. By **U1LAB**.

| | |
|---|---|
| ![Language files in Local Update](media/4-local-update.png) | ![New entry in the language menu](media/1-language-menu.png) |
| ![Home screen in Polish](media/2-home-polish.png) | ![Several added languages](media/3-menu-several.png) |

**[Demo video](media/u1lab-usb-languages-demo.mp4)** · **[Make a language file](https://u1lab.github.io/u1lab-usb-upgrade-language/)** ·
**[Polish example](docs/examples/pl-PL)**

> Unofficial project, not affiliated with Snapmaker or paxx12. Use at your own risk.
> Language files work only on firmware built with this overlay.

## Source layout
`overlays/firmware-extended/43-feature-u1lab-languages/` follows the paxx12 overlay layout (patches, root files,
build script, library source).

## Summary
Adds new rows to **Settings > Language** on the stock touchscreen UI, below the 9 factory languages. A language is a
small data file installed through the normal **Local Update** menu. Nothing is replaced and nothing is flashed when a
language is installed.

## `/usr/bin/gui` is not modified on disk
The file stays original (gui 2.1.2.159, md5 `a9d14b16073a4f57cb0b727c85af82d0`, 6563736 bytes). The language list is
compiled into it, so a small library (`u1lang.so`, `LD_PRELOAD`) extends it **in memory**, inside the `gui` process only.

It maps one small code and data block 0x200000 below the program base and rewrites **6 instructions**:

| Offset | Original instruction | What the redirected code does |
|---|---|---|
| `0x0EA8F4` | `bl 0x109e70` | builds one list button per added language, then calls the original |
| `0x0EA8F8` | `bl 0x0ea300` | when the list opens, marks the added language if it is the loaded one |
| `0x0EA4D0` | `bl 0x0ea300` | marks the selected row, including the added rows |
| `0x0EA4C4` | `b 0x0ea4cc` | maps a tap on an added row to language number 9 + n |
| `0x109A58` | `cmp w20, #8` | for numbers 9+ loads that language code; layout behaves like English |
| `0x0EA744` | `mov w2, #0x1f8` | makes the list taller by 0x38 per added language |

Pointers to the new buttons are kept just past the end of `.bss` (`0x2712D80`).

Before writing anything the library checks the file size and **every one of the 6 original instructions**. If anything
differs, it changes nothing and the factory menu is shown.

## Other changes (rootfs only)
| Path | Change |
|---|---|
| `/home/lava/bin/systemUpgrade.sh` | patched: a language file is installed and the script exits before any destructive step |
| `/usr/local/bin/u1-pakiet` | new: recognises, validates and installs language files |
| `/usr/local/bin/u1-jezyki` | new: SSH helper (status / enable / disable / remove) |
| `/usr/local/lib/u1lang.so` | new: the library described above |
| `/etc/hooks/lmd.d/40-u1-jezyki.sh` | new: copies language files, preloads the library, watchdog |

## Language files
- upfile container, so Local Update lists it; contains **only JSON** (screen strings and error messages) and a manifest.
- Nothing in the file is executed. SHA-256 check, strict file list, no links or paths outside, size limits.
- The MD5 of the first entry is wrong on purpose, so firmware without this feature aborts at unpack and flashes
  nothing (as with any broken upgrade file, it has already stopped Klipper and removed `/oem/.debug` by then).
- Up to 6 added languages.

## Safety
- If a single stable `gui` process is not seen within about 3.5 minutes after boot, the add-on disables itself and the
  printer reboots to the factory menu.
- It does nothing when `/usr/bin/gui` is bind-mounted (HelixScreen).
- Known limitation: any reboot or power-off during that window, even an intentional one, disables the add-on on
  the next start. Installing a language file again re-enables it.

## Maintenance
The offsets belong to this `gui` build. A new `gui` needs new offsets; until then the factory menu is shown.

## Tested
Base: paxx12 `develop-258e4ac`.
Code comments and on-printer messages are currently in Polish; they can be translated to English on request.
- **Real U1:** flashed from USB, Polish installed through Local Update, menu entry present, watchdog confirmed the
  start, a print was started.
- **Emulator:** other languages, several installs, recovery from a broken library, rejection on original firmware.
- **Not tested:** HelixScreen, removal from the screen menu (SSH only).

No Snapmaker firmware files are included in this repository.

## Building
Copy the overlay into a paxx12 `SnapmakerU1-Extended-Firmware` checkout and build the extended profile with it.
So far the overlay steps (patches, root files, scripts) were run on the `develop-258e4ac` image; a full run of
`create_firmware.sh` has not been tested yet. No firmware image is distributed here.

## Licence
GPL-3.0-or-later (see `LICENSE`). (c) 2026 U1LAB
