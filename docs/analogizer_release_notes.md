Commodore 64 for Analogue Pocket with Analogizer support. **Not tested on hardware** / **Sin probar en hardware**.

**English.** `RndMnkIII.openfpga-C64_Analogizer_<version>.zip` is the core with six bitstreams; a Chip32 loader
picks one from `analogizer.bin`. The loader is untested on this core: if it does not start or files do not load,
use the `_no-chip32.zip` package for your video output and pad group (a: DB15, NES, SNES, PC Engine, PS/2, Sega;
b: PSX, N64).

- Video: RGBS, RGsB, YPbPr, Y/C NTSC and PAL, VGA 31 kHz with scanlines.
- SNAC pads: DB15, NES, SNES, PC Engine, PSX, N64, Sega Mega Drive / Master System / Atari joystick (type `0x16`, not offered by Analogizer Toolbox yet).
- PS/2 keyboard and mouse with the PS/2 SNAC adapter.

**Español.** `RndMnkIII.openfpga-C64_Analogizer_<versión>.zip` es el core con seis bitstreams; un cargador Chip32
elige uno según `analogizer.bin`. El cargador no está probado en este core: si no arranca o no cargan los
ficheros, usa el paquete `_no-chip32.zip` de tu salida de vídeo y grupo de mandos (a: DB15, NES, SNES,
PC Engine, PS/2, Sega; b: PSX, N64).

- Vídeo: RGBS, RGsB, YPbPr, Y/C NTSC y PAL, VGA 31 kHz con scanlines.
- Mandos SNAC: DB15, NES, SNES, PC Engine, PSX, N64, Sega Mega Drive / Master System / joystick Atari (tipo `0x16`, Analogizer Toolbox aún no lo ofrece).
- Teclado y ratón PS/2 con el adaptador SNAC PS/2.
