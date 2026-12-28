# C64 con Analogizer: instalación (pre-release)

[English](analogizer_install.md) | **Español**

Descomprime en la raíz de la tarjeta SD de la Pocket. El core se instala como
`RndMnkIII.openfpga-C64_Analogizer`, junto a `defgenx.C64`, y usa los mismos ficheros de
`Assets/c64/common`. Los ajustes del menú son propios.

## Paquete principal: un core, seis bitstreams

Un cargador Chip32 lee `Assets/analogizer/common/analogizer.bin` al arrancar el core y carga:

| Salida de vídeo | DB15, NES, SNES, PC Engine, PS/2, Sega | PSX, N64 |
|---|---|---|
| RGBS, RGsB, YPbPr | `rgb_a` | `rgb_b` |
| Y/C NTSC, PAL | `yc_a` | `yc_b` |
| VGA 31 kHz | `vga_a` | `vga_b` |

Sin el fichero, o con Analogizer desactivado, carga `rgb_a`. Tras cambiar la configuración, sal del core y
vuelve a arrancarlo. VGA ofrece además RGBS y RGsB, no YPbPr.

## Si falla la carga de ficheros

El cargador Chip32 no se ha probado en una Pocket con este core. Si el core no arranca, o los programas,
discos, cintas o cartuchos no cargan desde el menú, instala encima un paquete
`..._<vídeo>-<mandos>_no-chip32.zip`: lleva un solo bitstream y arranca de la forma habitual. Todos usan el
mismo nombre de core.
