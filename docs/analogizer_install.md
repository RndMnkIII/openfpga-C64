# C64 with Analogizer: installation (pre-release)

**English** | [Español](analogizer_install.es.md)

Unzip onto the root of the Pocket SD card. The core installs as `RndMnkIII.openfpga-C64_Analogizer`, next to
`defgenx.C64`, and uses the same files in `Assets/c64/common`. Its menu settings are its own.

## Main package: one core, six bitstreams

A Chip32 loader reads `Assets/analogizer/common/analogizer.bin` when the core starts and loads:

| Video output | DB15, NES, SNES, PC Engine, PS/2, Sega | PSX, N64 |
|---|---|---|
| RGBS, RGsB, YPbPr | `rgb_a` | `rgb_b` |
| Y/C NTSC, PAL | `yc_a` | `yc_b` |
| VGA 31 kHz | `vga_a` | `vga_b` |

Without the file, or with the Analogizer disabled, it loads `rgb_a`. After changing the settings, quit the
core and start it again. VGA also offers RGBS and RGsB, not YPbPr.

## If loading files fails

The Chip32 loader has not been tested on a Pocket with this core. If the core does not start, or programs,
disks, tapes or cartridges do not load from the menu, install a `..._<video>-<pads>_no-chip32.zip` package
over it: it holds a single bitstream and boots the usual way. All of them use the same core name.
