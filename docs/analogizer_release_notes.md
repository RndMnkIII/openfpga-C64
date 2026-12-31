Commodore 64 for Analogue Pocket with Analogizer support / Commodore 64 para Analogue Pocket con soporte Analogizer.

## English

**Tested on hardware:** the RGB build with PS/2 pads group (`rgb_a`), loaded by the main package: boot, `.d64`
loading, PS/2 keyboard and mouse. **Not tested:** Y/C, VGA, PSX/N64 pads and the other SNAC pads.
**Known issue:** an SNES pad with the PS/2 adapter gave no response in an earlier build; this release has a
change meant to fix it, not yet confirmed. All six bitstreams meet timing.

`RndMnkIII.openfpga-C64_Analogizer_<version>.zip` is the core with six bitstreams; a Chip32 loader picks one
from `analogizer.bin`. If it fails, use the `_no-chip32.zip` package for your video output and pad group
(a: DB15, NES, SNES, PC Engine, PS/2, Sega; b: PSX, N64).

- Video: RGBS, RGsB, YPbPr, Y/C NTSC and PAL, VGA 31 kHz with scanlines.
- SNAC pads: DB15, NES, SNES, PC Engine, PSX, N64, Sega Mega Drive / Master System / Atari joystick (type `0x16`, not offered by Analogizer Toolbox yet).
- PS/2 keyboard and mouse with the PS/2 SNAC adapter.

## Español

**Probado en hardware:** la compilación RGB del grupo de mandos con PS/2 (`rgb_a`), cargada por el paquete
principal: arranque, carga de `.d64`, teclado y ratón PS/2. **Sin probar:** Y/C, VGA, mandos PSX/N64 y los
demás mandos SNAC. **Problema conocido:** un mando SNES con el adaptador PS/2 no respondía en una compilación
anterior; esta versión incluye un cambio para corregirlo, aún sin confirmar. Los seis bitstreams cumplen timing.

`RndMnkIII.openfpga-C64_Analogizer_<versión>.zip` es el core con seis bitstreams; un cargador Chip32 elige uno
según `analogizer.bin`. Si falla, usa el paquete `_no-chip32.zip` de tu salida de vídeo y grupo de mandos
(a: DB15, NES, SNES, PC Engine, PS/2, Sega; b: PSX, N64).

- Vídeo: RGBS, RGsB, YPbPr, Y/C NTSC y PAL, VGA 31 kHz con scanlines.
- Mandos SNAC: DB15, NES, SNES, PC Engine, PSX, N64, Sega Mega Drive / Master System / joystick Atari (tipo `0x16`, Analogizer Toolbox aún no lo ofrece).
- Teclado y ratón PS/2 con el adaptador SNAC PS/2.
