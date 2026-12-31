# Commodore 64 for Analogue Pocket, with Analogizer support

**English** · [Español](README.es.md)

An openFPGA port of [C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer), the MiSTer project's
Commodore 64 core (Sorgelig and contributors, built on Peter Wendrich's FPGA64), to the Analogue Pocket.

> **Analogizer support is new.** Tested on hardware: the RGB build with a PS/2 keyboard and mouse,
> booting through the Chip32 loader and loading `.d64` disks. Y/C, VGA and the SNAC pads are not confirmed yet.
> Packages with Analogizer are on [this repository's releases page](https://github.com/RndMnkIII/openfpga-C64/releases);
> those linked under [Installing](#installing) are of the original core, without Analogizer support.
> If something goes wrong, see [Troubleshooting](#troubleshooting).

![Commodore 64 core on an Analogue Pocket with Analogizer, a Sony HR Trinitron monitor, a PS/2 keyboard and a mouse](docs/img/analogizer_setup.jpg)

*Analogue Pocket + Analogizer on a Sony HR Trinitron monitor, with a PS/2 keyboard and mouse.*

## Features

* C64 and C64C (6581 or 8580 SID, 6569/8565 VIC-II, 6526/8521 CIA), PAL and NTSC
* Ready to run: the C64 and 1541 ROMs come with the core; no BIOS file needed
* A **1541 disk drive** with `.d64` and `.g64` images, read **and write** (writes go back to the file on
  the card in the background); it becomes a 1581 for `.d81` images
* `.prg` and `.t64` programs (loaded and started with RUN), `.crt` cartridges, `.tap` tapes
* Loadable System ROM: JiffyDOS, DolphinDOS, SpeedDOS (same files as on MiSTer)
* REU up to 16 MB, second SID (stereo), C128 / smart turbo at 2x, 3x or 4x
* 1351 mouse, user port 4-player adapter (Dock controllers 3 and 4)
* Playable handheld, no typing needed:
  * **autostart** — a disk or tape picked at the BASIC prompt is loaded and run (`LOAD"*",8,1` / `RUN`
    typed for you); picked during a game, it is just inserted, for disk swaps
  * joystick, keys and mouse pad modes (Start), on-screen keyboard (Select), joystick port swap (hold Select)
  * a loading screen with progress for cartridges, tapes and disk images

  ![On-screen keyboard](docs/osk.png)

* Dock USB keyboard and mouse

## Analogizer

Packages are on the [releases page](https://github.com/RndMnkIII/openfpga-C64/releases); see [installation](docs/analogizer_install.md).

The [Analogizer](https://github.com/RndMnkIII/Analogizer) adapter adds analog video and SNAC ports.

| Feature | Supported |
|---|---|
| Video | RGBS, RGsB and YPbPr (RGB build); Y/C PAL and NTSC (Y/C build); 31 kHz VGA (RGBHV) with 0/25/50/75 % scanlines, plus RGBS and RGsB (VGA build) |
| SNAC pads | DB15, NES, SNES, PC Engine (2 buttons, 6 buttons, multitap); Sega Mega Drive, Master System and Atari/C64 joystick (not yet tested on hardware) |
| PS/2 keyboard and mouse | alone, or with NES, SNES or DB15 pads; needs the PS/2 SNAC adapter |

Settings are read from `Assets/analogizer/common/analogizer.bin`, written by the Analogizer
configuration tool. It selects the video output, the SNAC controller, which player each pad drives and
whether the Pocket screen is blanked. SNAC pads replace the Pocket's pads 1 and 2. The PS/2 mouse works as
a 1351. PSX and N64 pads come in a separate pad group (bitstreams of their own), not yet tested: that group has no
PS/2, DB15, NES, SNES, PC Engine or Sega.

**Sega pad** (SNAC type `0x16`): the Mega Drive 3 and 6 button pads, the Master System pad and an Atari/C64
joystick are told apart automatically, one player, with the DB9 SNAC wiring of the SMS core. The Analogizer
Toolbox does not offer this type yet. Buttons, as the pad mode table below names them:

| Sega pad | Acts as |
|---|---|
| Mega Drive B, Master System 1, joystick fire | A (fire) |
| Mega Drive C, Master System 2 | B |
| Mega Drive A | X |
| X, Y, Z | Y, L, R |
| Start | Start |
| Start + A, Mode, or 1 + 2 on Master System | Select |

A one-button joystick has no way to act as Select: use the Pocket's buttons.

The VGA output keeps the C64's refresh rate: about 50 Hz on a PAL machine, which many VGA monitors reject,
and about 60 Hz on NTSC.

The on-screen keyboard, the labels and the loading screen appear on the analog output only with *Core OSD*
enabled in `analogizer.bin`. With it off and the Pocket screen blanked, the keyboard is not visible anywhere.

## PS/2 keyboard

Keys are mapped by physical position, as on MiSTer. The sheets below show the C64 keyboard, what each key
of a US or Spanish PS/2 keyboard sends, and useful combinations.

![C64 keyboard](docs/img/keyboard/c64_keyboard_en.png)

![US PS/2 keyboard](docs/img/keyboard/ps2_us_en.png)

![Spanish PS/2 keyboard](docs/img/keyboard/ps2_spanish_en.png)

![Useful key combinations](docs/img/keyboard/c64_combos_en.png)

## Installing

Put the microSD card in your computer and run the installer from the
[latest release](https://github.com/defgenx/openfpga-C64/releases):

| System        | Run                                                          |
|---------------|--------------------------------------------------------------|
| Windows       | put `install.bat` and `install.ps1` in one folder, double-click `install.bat` |
| macOS / Linux | `chmod +x install.sh && ./install.sh`                        |

It finds the Pocket card, copies the core and the guide, and offers to eject the card. It **asks before
replacing any file already on the card** (`[y]es / [N]o / [a]ll / [s]kip all`; Enter keeps your file).
Or unzip `defgenx.C64.zip` onto the card root by hand.

On the Pocket: *openFPGA → Commodore 64*. It boots to BASIC. Put your files in `Assets/c64/common/` and
load them from *Core Settings → Program / Cartridge / Disk / Tape*. Full guide:
**[INSTALL.md](INSTALL.md)**.

Installer options:

| macOS / Linux        | Windows          | Does                                                   |
|----------------------|------------------|--------------------------------------------------------|
| `--dry-run`          | `-DryRun`        | show what would be copied, change nothing              |
| `--sd /Volumes/NAME` | `-SD E:\`        | install to this card instead of searching for it       |
| `--reset-settings`   | `-ResetSettings` | also erase the core's saved settings (asks first)      |

## Loading software

| File                | Slot        | What happens                                                         |
|---------------------|-------------|----------------------------------------------------------------------|
| `.prg` `.t64`       | Program     | the C64 resets, the program is put in memory and `RUN` is typed; a running game cartridge is removed |
| `.crt`              | Cartridge   | the C64 restarts with the cartridge; *Reset & Detach Cart* removes it |
| `.d64` `.g64` `.d81`| Disk        | at the BASIC prompt: loaded and run (autostart); otherwise inserted in drive 8 |
| `.tap`              | Tape        | at the BASIC prompt: loaded and run (Shift + Run/Stop typed for you)  |
| `.rom` `.bin`       | System ROM  | replaces the C64 + 1541 ROMs (MiSTer's format: BASIC + KERNAL + 1541) |

A `.t64` loads its first program (the one stored first in the file), like a `.prg`. A few `.t64` hold
several programs: with the card in your computer, double-click **`convert-t64.command`** (macOS) or
**`convert-t64.bat`** (Windows). It finds the card and writes one `.prg` per program next to every `.t64`
in `Assets/c64/common` and its subfolders. Existing `.prg` files are kept, so run it again after adding games.

Autostart only types when the C64 is at the BASIC prompt, so a disk picked while a game asks for
"side 2" is simply swapped in. Set *Autostart* to *Off* to always insert disks without typing. Disks and
the System ROM are remembered and come back at the next start (and autostart then runs the disk);
programs, cartridges and tapes are not. Writing to a disk is saved to its file on the card a moment later (½ s after the drive stops
writing); set *Write Protect* to keep a disk unchanged.

## Controls

No keyboard needed. **Start** cycles the pad between three modes; a JOYSTICK / KEYS / MOUSE label
confirms each switch. It starts in joystick mode.

| Button     | Joystick (default)        | Keys          | Mouse (1351, port 1) | On-screen keyboard  |
|------------|---------------------------|---------------|----------------------|---------------------|
| D-pad      | joystick                  | cursor keys   | move the pointer     | move the key cursor |
| A          | fire                      | Space         | left button          | press the key       |
| B          | Space                     | Return        | right button         | close the keyboard  |
| X          | Return                    | F1            | Space                | –                   |
| Y          | F1                        | F3            | Return               | –                   |
| L          | Run/Stop                  | Run/Stop      | Run/Stop             | –                   |
| R          | F7                        | F5            | F1                   | –                   |
| **Select** | show keyboard; **hold**: swap joystick port | show keyboard | show keyboard | close the keyboard  |
| **Start**  | → keys                    | → mouse       | → joystick           | –                   |

The pad is joystick **port 2** by default, where most games read it. If a game ignores the joystick,
**hold Select** for a moment: the pad moves to the other port (a PORT 1 / PORT 2 label confirms it).
*Joystick Port* in the menu sets the port it starts on. A second controller in the Dock is the other port. On the on-screen keyboard CTRL, SHIFT and C= are sticky:
press SHIFT, then the key. `RS` is Run/Stop, `RE` Restore, `HM` Clr/Home, `DL` Inst/Del, `SL` Shift Lock.
In the Dock, a USB keyboard works like the C64's (Esc = Run/Stop, Tab = C=, F11 = Restore,
Home = Clr/Home). Details: [docs/input.md](docs/input.md).

## Core settings

On the Pocket: press the Analogue button while the core runs → *Core Settings*.

| Setting             | Values                                   | Notes                                                |
|---------------------|------------------------------------------|------------------------------------------------------|
| Reset               | –                                        | resets the C64, keeps the cartridge                  |
| Reset & Detach Cart | –                                        | resets without the cartridge                         |
| Model               | C64 (6581 SID) / C64C (8580 SID)         | also picks the VIC-II and CIA of that model          |
| Video               | PAL / NTSC, with or without border       | resets the C64 on a PAL/NTSC change; most European software needs PAL; *no border* fills the screen with the 320×200 area |
| Turbo               | Off / C128 / Smart, each at 2x / 3x / 4x | faster CPU; Smart fixes games such as Into the Eagle's Nest |
| Joystick Port       | Port 2 / Port 1                          | which port the Pocket's pad is. One source per port: a mouse takes port 1 and no pad reaches it; with pad 1 on port 1 the Dock or PS/2 mouse is unplugged |
| Pad Mode            | Joystick / Keys / Mouse                  | the mode the pad starts in; Start cycles them        |
| Pots                | Auto / Paddles / Fire 2-3 / No PS/2 Mouse | *Auto*: the 1351 when a mouse is used. *Paddles*: a Dock stick (or D-pad left/right) turns the paddle, A is its button. *Fire 2-3*: B and X are the second and third fire buttons. *No PS/2 Mouse*: like *Auto*, with the Analogizer PS/2 mouse unplugged from the C64 (no 1351, motion or buttons) |
| Second SID          | Off / D420 / D500 / DE00 / DF00          | stereo: the second SID on the right channel          |
| Autostart           | On / Off                                 | load and run a disk or tape picked at the BASIC prompt |
| REU                 | Off / 512 KB / 2 MB / 16 MB              | RAM Expansion Unit                                   |
| Write Protect       | Off / On                                 | applies to the next disk inserted                    |
| Palette             | Colodore, Ultimate, Pepto, VICE …        |                                                      |
| Drive Display       | Activity / If Mounted / Off              | drive number and track on screen (red while writing) |
| Tape Play/Pause     | –                                        | the tape normally starts and stops by itself         |

Settings are saved on the card (`Settings/defgenx.C64/`) and come back at the next start.

## Troubleshooting

| What you see | What to do |
|---|---|
| **"Load error in 'core'" / "General error"** when starting the core | An old or mixed install. Run the installer again and answer **a** (replace all), or delete `Cores/defgenx.C64/` from the card first. |
| **Black or rolling picture after changing a setting** | Erase the saved settings: `./install.sh --reset-settings` (Windows: `install.bat -ResetSettings`), or delete `Settings/defgenx.C64/` on the card. |
| **`?DEVICE NOT PRESENT ERROR`** | No disk in the drive: pick one in *Disk*. Only drive 8 exists. A `.d64` smaller than 174,848 bytes is not a disk image. |
| **The joystick does nothing** | Press **Start** until the label shows JOYSTICK, then **hold Select** to swap the port. |
| **A disk did not start by itself** | The C64 was not at the BASIC prompt (or *Autostart* is off): *Reset*, then pick the disk again, or type `LOAD"*",8,1` and `RUN`. |
| **A game runs too fast / music too high** | It is an NTSC game on PAL or the reverse: change *Video*. |
| **A game cannot save** | *Write Protect* is on (re-insert the disk after changing it). |
| **A folder of games looks empty** | The files are not a type the core loads (`.zip`, `.d71`, …): unzip archives. |
| **A protected disk does not load** | Try the `.g64` version of the disk; `.d64` cannot hold copy protection. |

When reporting a problem, please say which version (`version` in `Cores/defgenx.C64/core.json`), the
settings you changed, and what is on screen.

## Building

Requirements: Quartus Prime Lite 21.1 (the Pocket's Cyclone V 5CEBA4), or Docker, plus Python 3.

```sh
git clone --recursive <this repo>
./build.sh            # compile (native quartus_sh if on PATH, else the raetro/quartus Docker image) and package
./build.sh package    # only package an existing src/fpga/output_files/ap_core.rbf
```

On Apple Silicon the Docker build runs under x86 emulation and is slow; the image needs ~15 GB of free
space in Docker's VM.

The platform picture `dist/Platforms/_images/c64.bin` is generated: edit `tools/gen_platform_image.py`
and run `python3 tools/gen_platform_image.py [preview.png]`.

## Tests

```sh
make -C sim           # needs Icarus Verilog, Python 3 and nvc (VHDL)
```

* `gcr`: the FPGA's D64 → GCR track synthesis is checked byte for byte against a port of Main_MiSTer's
  `c64_synthesize_gcr_track()` on every speed zone, and the GCR → D64 decoder on tracks rotated by any
  number of bits and with a damaged sector header.
* `hid`: `hid_c64` key make/break events and mouse reports.
* `media`: `c64_media` + `ddram_psram` against models of APF's target commands, the Pocket's PSRAM and
  the C64 — PRG streaming with `ioctl_wait`, T64s streamed as the PRG `tools/t64_to_prg.py` extracts
  (wrong end addresses, entries out of order, no program), a D64 mounted as a G64 identical to MiSTer's,
  a 1541 track written back into D64 sectors, a G64 copied and written back, D81 sectors read and written.
* `autostart`: `LOAD"*",8,1` / `RUN` typed for a disk at the prompt, Shift+Run/Stop for a tape, nothing
  for a disk swapped in during a game.
* `osk`: renders the on-screen keyboard and the loading screen to `sim/video/*.png`.
* `video`: `c64_video` fed with C64_MiSTer's own VIC-II and `video_sync` (simulated with nvc): exact
  line and frame sizes for PAL/NTSC with and without borders, and the 320×200 window exactly on the
  display area.

```sh
make -C sim/system    # needs Verilator 5 and Docker (GHDL converts the VHDL); about 6 minutes once built
```

The whole core (`core_top` with the real APF command handler, `c64_top`, C64_MiSTer's SDRAM controller
against an SDRAM model) boots to `READY.`, then loads a PRG, a T64, a CRT and a TAP picked at runtime and
checks they run. What is converted or stubbed: [sim/system/README.md](sim/system/README.md).

## Known gaps

* Not yet tested on a real Pocket: SDRAM timing and PSRAM in particular need confirming.
* One drive (8) instead of MiSTer's two, and no OPL2 Sound Expander: with both, the core needs ~20% more
  logic than the Pocket's FPGA has. Two-disk games are played by swapping disks in drive 8.
* No 1571 / `.d71`, no EasyFlash saving back to the `.crt`. A `.t64` loads only its first program.
* No user port RS-232, no external IEC. Paddles are emulated with a Dock stick or the D-pad (*Pots*).
* The RTC is set once at boot (used by GEOS with the CP-Clock F83 driver).

## Documentation

* [docs/architecture.md](docs/architecture.md) — how the MiSTer framework was replaced, media flow, settings map
* [docs/video.md](docs/video.md) — measured VIC-II windows and scaler modes
* [docs/input.md](docs/input.md) — controls, Dock keyboard/mouse translation, on-screen keyboard

## Credits and licence

* [C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer) by Sorgelig and contributors — FPGA64 by
  Peter Wendrich, the 1541/1581 by darfpga, Sorgelig and Robin Wünderlich, the SID by Dar and
  contributors — GPL. Included unmodified as a submodule; `c64_top.sv` is derived
  from its `c64.sv`, `core/c1541_logic.sv` is its `c1541_logic.sv` with a drive RAM board added, and
  `core/cpu_6510.vhd` its `cpu_6510.vhd` with the DolphinDOS STOP check fix. The D64 ↔ GCR conversion follows
  [Main_MiSTer](https://github.com/MiSTer-devel/Main_MiSTer)'s `support/c64/c64.cpp` (GPL).
* Analogue's [openFPGA core template](https://github.com/open-fpga/core-template) (`src/fpga/apf`,
  `core_bridge_cmd.v`).
* `psram.sv`, `sound_i2s.sv` and `sync_fifo.sv` from
  [analogue-pocket-utils](https://github.com/agg23/analogue-pocket-utils) by Adam Gastineau — MIT.
* On-screen keyboard font: [font8x8](https://github.com/dhepper/font8x8) by Daniel Hepper — public domain.

The Pocket-specific code in this repository is distributed under the GPL (v2 or later), like the core it
builds on: see [LICENSE](LICENSE). The release zip carries it as `C64-LICENSE.txt`. Files taken from other
projects keep their own licence (MIT for agg23's, public domain for the font), stated at the top of each file.
