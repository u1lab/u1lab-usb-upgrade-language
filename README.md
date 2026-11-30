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

## How it started and how it developed
<sub>Work by U1LAB on U1 touchscreen languages, oldest first. Dates and times in CET. "Emulator" means a simulated printer on a computer.</sub>

| Date and time | Step |
|---|---|
| 21 Nov 2026, 21:19 | **Our first approach: substitution.** The language list is compiled into `gui`, so Polish takes the Turkish slot (the `tr-TR` files and the "Türkçe" label). A script does this in the user's own official firmware; no firmware is distributed. [Issue #917](https://github.com/paxx12-snapmaker-u1/SnapmakerU1-Extended-Firmware/issues/917) |
| 21 Nov 2026, 23:06 | **The script:** [`polski.sh`](https://github.com/mdrv95dd6s-hub/snapmaker-u1-polish/blob/2b23844bc0a228c572d81b3b7a57f03b174606f0/polski.sh) ([repository](https://github.com/mdrv95dd6s-hub/snapmaker-u1-polish)). Time of the commit; the repository was published again with this commit on 30 Nov 2026 |
| 23 Nov 2026, 21:17 | First web page for installing languages over SSH (in a development repository that is not public) |
| 26 Nov 2026, 21:43 | **Public [web page, scripts and double-click files](https://github.com/u1lab/snapmaker-u1-languages)** for Mac and Windows (Windows files not tested on a real Windows). Language files are added over SSH to the system overlay; `gui` and the firmware are not changed |
| 27 Nov 2026, 14:57 | Polish as an **additional** (10th) menu entry, the factory languages stay: real U1, installed over the network with a locally modified `gui` |
| 27 Nov 2026, 17:57 | The same menu entry through a separate library, `gui` file not modified (emulator) |
| 28 Nov 2026, 11:01 | Language files installed from a **USB stick** through Local Update (emulator) |
| 28 Nov 2026, 17:53 | Build v1 with USB language files, then checked on a real U1 |
| 28 Nov 2026, 22:50 | [Public repository for the USB version](https://github.com/u1lab/u1lab-usb-upgrade-language) |
| 28 Nov 2026, 23:05 | [Pull request #931](https://github.com/paxx12-snapmaker-u1/SnapmakerU1-Extended-Firmware/pull/931) opened; managing languages **from the web page** announced |
| 29 Nov 2026, 09:39 | Build v2: web page card (change, add, remove), language changes blocked during printing (emulator, then real U1) |
| 29 Nov 2026, 16:07 | Screenshot and video of the web page added to the pull request |
| 29 Nov 2026, 16:34 | Build v3: the card follows the screen language; mandatory translation check (emulator) |
| 29 Nov 2026, 19:31 | Build v4: stricter translation check, clearer messages (emulator) |
| 30 Nov 2026, 13:58 | Information added: language files survive firmware updates (real U1 v1 to v2; simulated v2 to v4) |

<sub>Builds v1 to v4 are development builds and are not published; for a build the time is when it was built.</sub>

## Licence
GPL-3.0-or-later (see `LICENSE`). (c) 2026 U1LAB
