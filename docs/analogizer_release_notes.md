Commodore 64 for Analogue Pocket with Analogizer support / Commodore 64 para Analogue Pocket con soporte Analogizer.

## English

**Fixed since 0.2.8**
- Picking another disk or file after the core has booted now works with the Chip32 loader.
- Timing closure of the VGA PSX/N64 build: a combinational loop in the cartridge logic is gone. Kingsoft Business Basic (CRT type 54), the only cartridge it affects, is untested.

**Tested on hardware:** the RGB build with PS/2 pads group (`rgb_a`), loaded by the main package: boot, `.d64`
loading, PS/2 keyboard and mouse. Changing disks without restarting the core is confirmed on a Pocket. **Not tested:** Y/C, VGA, PSX/N64 pads and the other SNAC pads.
An SNES pad with the PS/2 adapter responds. A control port takes either a mouse or a pad, never both. All six bitstreams meet timing.

`RndMnkIII.openfpga-C64_Analogizer_<version>.zip` is the core with six bitstreams; a Chip32 loader picks one
from `analogizer.bin`. If it fails, use the `_no-chip32.zip` package for your video output and pad group
(a: DB15, NES, SNES, PC Engine, PS/2, Sega; b: PSX, N64).

- Video: RGBS, RGsB, YPbPr, Y/C NTSC and PAL, VGA 31 kHz with scanlines.
- SNAC pads: DB15, NES, SNES, PC Engine, PSX, N64, Sega Mega Drive / Master System / Atari joystick (type `0x16`, not offered by Analogizer Toolbox yet).
- PS/2 keyboard and mouse with the PS/2 SNAC adapter. *Pots: No PS/2 Mouse* unplugs the mouse from the C64.

## Español

**Corregido desde la 0.2.8**
- Con el cargador Chip32, ya se puede elegir otro disco o fichero después de arrancar el core.
- Timing de la variante VGA PSX/N64: eliminado un bucle combinacional en la lógica de cartuchos. El Kingsoft Business Basic (CRT tipo 54), el único cartucho afectado, está sin probar.

**Probado en hardware:** la compilación RGB del grupo de mandos con PS/2 (`rgb_a`), cargada por el paquete
principal: arranque, carga de `.d64`, teclado y ratón PS/2. El cambio de disco sin reiniciar el core está confirmado en una Pocket. **Sin probar:** Y/C, VGA, mandos PSX/N64 y los
demás mandos SNAC. Un mando SNES con el adaptador PS/2 responde. Cada puerto de control recibe el ratón o el mando,
nunca ambos. Los seis bitstreams cumplen timing.

`RndMnkIII.openfpga-C64_Analogizer_<versión>.zip` es el core con seis bitstreams; un cargador Chip32 elige uno
según `analogizer.bin`. Si falla, usa el paquete `_no-chip32.zip` de tu salida de vídeo y grupo de mandos
(a: DB15, NES, SNES, PC Engine, PS/2, Sega; b: PSX, N64).

- Vídeo: RGBS, RGsB, YPbPr, Y/C NTSC y PAL, VGA 31 kHz con scanlines.
- Mandos SNAC: DB15, NES, SNES, PC Engine, PSX, N64, Sega Mega Drive / Master System / joystick Atari (tipo `0x16`, Analogizer Toolbox aún no lo ofrece).
- Teclado y ratón PS/2 con el adaptador SNAC PS/2. *Pots: No PS/2 Mouse* desconecta el ratón del C64.
