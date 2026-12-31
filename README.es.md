# Commodore 64 para Analogue Pocket, con soporte para Analogizer

[English](README.md) · **Español**

Port openFPGA a Analogue Pocket de [C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer), el core de
Commodore 64 del proyecto MiSTer (Sorgelig y colaboradores, basado en el FPGA64 de Peter Wendrich).

> **El soporte para Analogizer es nuevo.** Probado en hardware: la compilación RGB con teclado y ratón PS/2,
> arrancando con el cargador Chip32 y cargando discos `.d64`. Y/C, VGA y los mandos SNAC aún no están confirmados.
> Los paquetes con Analogizer están en la [página de releases de este repositorio](https://github.com/RndMnkIII/openfpga-C64/releases);
> los enlazados en [Instalación](#instalación) son los del core original, sin Analogizer.
> Si algo falla, consulta [Solución de problemas](#solución-de-problemas).

![Core Commodore 64 en una Analogue Pocket con Analogizer, monitor Sony HR Trinitron, teclado PS/2 y ratón](docs/img/analogizer_setup.jpg)

*Analogue Pocket + Analogizer en un monitor Sony HR Trinitron, con teclado y ratón PS/2.*

## Características

* C64 y C64C (SID 6581 u 8580, VIC-II 6569/8565, CIA 6526/8521), PAL y NTSC
* Listo para usar: las ROM del C64 y de la 1541 van incluidas; no hace falta BIOS
* Una **unidad de disco 1541** con imágenes `.d64` y `.g64`, lectura **y escritura** (los cambios vuelven
  al fichero de la tarjeta en segundo plano); con imágenes `.d81` pasa a ser una 1581
* Programas `.prg` y `.t64` (se cargan y arrancan con RUN), cartuchos `.crt`, cintas `.tap`
* ROM de sistema cargable: JiffyDOS, DolphinDOS, SpeedDOS (los mismos ficheros que en MiSTer)
* REU de hasta 16 MB, segundo SID (estéreo), turbo C128 / smart a 2x, 3x o 4x
* Ratón 1351, adaptador de 4 jugadores del puerto de usuario (mandos 3 y 4 del Dock)
* Se puede jugar en la consola sin teclear:
  * **arranque automático**: un disco o cinta elegido en el prompt de BASIC se carga y ejecuta (se teclea
    `LOAD"*",8,1` / `RUN` por ti); si se elige durante un juego, solo se inserta, para cambiar de disco
  * modos de mando joystick, teclas y ratón (Start), teclado en pantalla (Select), cambio de puerto de
    joystick (mantener Select)
  * pantalla de carga con progreso para cartuchos, cintas e imágenes de disco

  ![Teclado en pantalla](docs/osk.png)

* Teclado y ratón USB en el Dock

## Analogizer

Los paquetes están en la [página de releases](https://github.com/RndMnkIII/openfpga-C64/releases); consulta la [instalación](docs/analogizer_install.es.md).

El adaptador [Analogizer](https://github.com/RndMnkIII/Analogizer) añade vídeo analógico y puertos SNAC.

| Función | Admitido |
|---|---|
| Vídeo | RGBS, RGsB y YPbPr (compilación RGB); Y/C PAL y NTSC (compilación Y/C); VGA 31 kHz (RGBHV) con scanlines 0/25/50/75 %, además de RGBS y RGsB (compilación VGA) |
| Mandos SNAC | DB15, NES, SNES, PC Engine (2 botones, 6 botones, multitap); Sega Mega Drive, Master System y joystick Atari/C64 (aún sin probar en hardware) |
| Teclado y ratón PS/2 | solos o con mandos NES, SNES o DB15; requiere el adaptador SNAC PS/2 |

La configuración se lee de `Assets/analogizer/common/analogizer.bin`, que genera la herramienta de
configuración de Analogizer. Elige la salida de vídeo, el mando SNAC, qué jugador controla cada mando y
si se apaga la pantalla de la Pocket. Los mandos SNAC sustituyen a los mandos 1 y 2 de la Pocket. El
ratón PS/2 funciona como un 1351. Los mandos de PSX y N64 van en un grupo aparte (bitstreams propios), aún sin probar: ese grupo no incluye
PS/2, DB15, NES, SNES, PC Engine ni Sega.

**Mando Sega** (tipo SNAC `0x16`): los mandos Mega Drive de 3 y 6 botones, el de Master System y un joystick
Atari/C64 se distinguen automáticamente, un jugador, con el cableado DB9 SNAC del core de SMS. Analogizer
Toolbox todavía no ofrece este tipo. Botones, con los nombres de la tabla de modos del mando:

| Mando Sega | Actúa como |
|---|---|
| B de Mega Drive, 1 de Master System, disparo del joystick | A (disparo) |
| C de Mega Drive, 2 de Master System | B |
| A de Mega Drive | X |
| X, Y, Z | Y, L, R |
| Start | Start |
| Start + A, Mode, o 1 + 2 en Master System | Select |

Un joystick de un botón no puede actuar como Select: usa los botones de la Pocket.

La salida VGA mantiene la frecuencia de refresco del C64: unos 50 Hz en una máquina PAL, que muchos
monitores VGA rechazan, y unos 60 Hz en NTSC.

El teclado en pantalla, las etiquetas y la pantalla de carga salen por la salida analógica solo con *Core OSD*
activado en `analogizer.bin`. Si está desactivado y la pantalla de la Pocket apagada, el teclado no se ve en
ningún sitio.

## Teclado PS/2

Las teclas se asignan por posición física, como en MiSTer. Las láminas muestran el teclado del C64, qué
envía cada tecla de un teclado PS/2 español o americano y las combinaciones útiles.

![Teclado del C64](docs/img/keyboard/c64_keyboard_es.png)

![Teclado PS/2 español](docs/img/keyboard/ps2_spanish_es.png)

![Teclado PS/2 americano](docs/img/keyboard/ps2_us_es.png)

![Combinaciones útiles](docs/img/keyboard/c64_combos_es.png)

## Instalación

Pon la tarjeta microSD en el ordenador y ejecuta el instalador de la
[última versión](https://github.com/defgenx/openfpga-C64/releases):

| Sistema       | Ejecutar                                                     |
|---------------|--------------------------------------------------------------|
| Windows       | pon `install.bat` e `install.ps1` en una carpeta y haz doble clic en `install.bat` |
| macOS / Linux | `chmod +x install.sh && ./install.sh`                        |

Busca la tarjeta de la Pocket, copia el core y la guía y ofrece expulsar la tarjeta. **Pregunta antes de
sustituir cualquier fichero que ya esté en ella** (`[y]es / [N]o / [a]ll / [s]kip all`; Intro conserva el
tuyo). También puedes descomprimir `defgenx.C64.zip` en la raíz de la tarjeta.

En la Pocket: *openFPGA → Commodore 64*. Arranca en BASIC. Pon tus ficheros en `Assets/c64/common/` y
cárgalos desde *Core Settings → Program / Cartridge / Disk / Tape*. Guía completa:
**[INSTALL.es.md](INSTALL.es.md)**.

Opciones del instalador:

| macOS / Linux        | Windows          | Qué hace                                               |
|----------------------|------------------|--------------------------------------------------------|
| `--dry-run`          | `-DryRun`        | muestra qué se copiaría, sin cambiar nada              |
| `--sd /Volumes/NAME` | `-SD E:\`        | instala en esa tarjeta sin buscarla                    |
| `--reset-settings`   | `-ResetSettings` | además borra los ajustes guardados del core (pregunta) |

## Cargar programas

| Fichero             | Ranura      | Qué ocurre                                                           |
|---------------------|-------------|----------------------------------------------------------------------|
| `.prg` `.t64`       | Program     | el C64 se reinicia, el programa se copia a memoria y se teclea `RUN`; se quita el cartucho de juego activo |
| `.crt`              | Cartridge   | el C64 reinicia con el cartucho; *Reset & Detach Cart* lo quita      |
| `.d64` `.g64` `.d81`| Disk        | en el prompt de BASIC: se carga y ejecuta; si no, se inserta en la unidad 8 |
| `.tap`              | Tape        | en el prompt de BASIC: se carga y ejecuta (se pulsa Shift + Run/Stop por ti) |
| `.rom` `.bin`       | System ROM  | sustituye las ROM del C64 y la 1541 (formato de MiSTer: BASIC + KERNAL + 1541) |

Un `.t64` carga su primer programa (el primero guardado en el fichero), como un `.prg`. Algunos contienen
varios: con la tarjeta en el ordenador, haz doble clic en **`convert-t64.command`** (macOS) o
**`convert-t64.bat`** (Windows). Busca la tarjeta y escribe un `.prg` por programa junto a cada `.t64` de
`Assets/c64/common` y sus subcarpetas. Los `.prg` existentes se conservan, así que puedes repetirlo al
añadir juegos.

El arranque automático solo teclea cuando el C64 está en el prompt de BASIC, por lo que un disco elegido
cuando el juego pide la «cara 2» simplemente se cambia. Pon *Autostart* en *Off* para insertar siempre sin
teclear. Los discos y la ROM de sistema se recuerdan en el siguiente arranque (y el disco se ejecuta); los
programas, cartuchos y cintas no. Lo escrito en un disco se guarda en su fichero al momento (½ s después
de que la unidad deje de escribir); activa *Write Protect* para no modificarlo.

## Controles

No hace falta teclado. **Start** recorre tres modos del mando y la etiqueta JOYSTICK / KEYS / MOUSE lo
confirma. Arranca en modo joystick.

| Botón      | Joystick (inicial)        | Teclas        | Ratón (1351, puerto 1) | Teclado en pantalla |
|------------|---------------------------|---------------|------------------------|---------------------|
| Cruceta    | joystick                  | cursores      | mueve el puntero       | mueve la selección  |
| A          | disparo                   | Espacio       | botón izquierdo        | pulsa la tecla      |
| B          | Espacio                   | Return        | botón derecho          | cierra el teclado   |
| X          | Return                    | F1            | Espacio                | –                   |
| Y          | F1                        | F3            | Return                 | –                   |
| L          | Run/Stop                  | Run/Stop      | Run/Stop               | –                   |
| R          | F7                        | F5            | F1                     | –                   |
| **Select** | muestra teclado; **mantener**: cambia puerto | muestra teclado | muestra teclado | cierra el teclado |
| **Start**  | → teclas                  | → ratón       | → joystick             | –                   |

El mando es por defecto el joystick del **puerto 2**, el que leen la mayoría de juegos. Si un juego no
responde, **mantén Select** un momento: el mando pasa al otro puerto (lo confirma PORT 1 / PORT 2).
*Joystick Port* fija en el menú el puerto inicial. Un segundo mando en el Dock usa el otro puerto. En el
teclado en pantalla CTRL, SHIFT y C= son pegajosas: pulsa SHIFT y luego la tecla. `RS` es Run/Stop, `RE`
Restore, `HM` Clr/Home, `DL` Inst/Del, `SL` Shift Lock. En el Dock, un teclado USB funciona como el del C64
(Esc = Run/Stop, Tab = C=, F11 = Restore, Home = Clr/Home). Detalles:
[docs/input.es.md](docs/input.es.md).

## Ajustes del core

En la Pocket: pulsa el botón Analogue con el core en marcha → *Core Settings*.

| Ajuste              | Valores                                  | Notas                                                |
|---------------------|------------------------------------------|------------------------------------------------------|
| Reset               | –                                        | reinicia el C64 y conserva el cartucho               |
| Reset & Detach Cart | –                                        | reinicia sin el cartucho                             |
| Model               | C64 (6581 SID) / C64C (8580 SID)         | elige también el VIC-II y la CIA de ese modelo       |
| Video               | PAL / NTSC, con o sin borde              | al cambiar PAL/NTSC reinicia el C64; casi todo el software europeo necesita PAL; *no border* llena la pantalla con el área de 320×200 |
| Turbo               | Off / C128 / Smart, a 2x / 3x / 4x       | CPU más rápida; Smart arregla juegos como Into the Eagle's Nest |
| Joystick Port       | Port 2 / Port 1                          | puerto del mando de la Pocket. Una sola fuente por puerto: el ratón ocupa el puerto 1 y ningún mando llega a él; con el mando 1 en el puerto 1, el ratón del Dock o PS/2 queda desconectado |
| Pad Mode            | Joystick / Keys / Mouse                  | modo inicial del mando; Start los recorre            |
| Pots                | Auto / Paddles / Fire 2-3 / No PS/2 Mouse | *Auto*: el 1351 cuando se usa un ratón. *Paddles*: un stick del Dock (o izquierda/derecha de la cruceta) gira el paddle, A es su botón. *Fire 2-3*: B y X son el segundo y tercer disparo. *No PS/2 Mouse*: como *Auto*, con el ratón PS/2 del Analogizer desconectado del C64 (sin 1351, movimiento ni botones) |
| Second SID          | Off / D420 / D500 / DE00 / DF00          | estéreo: el segundo SID por el canal derecho         |
| Autostart           | On / Off                                 | carga y ejecuta el disco o cinta elegido en el prompt |
| REU                 | Off / 512 KB / 2 MB / 16 MB              | expansión de memoria RAM                             |
| Write Protect       | Off / On                                 | se aplica al siguiente disco insertado               |
| Palette             | Colodore, Ultimate, Pepto, VICE …        |                                                      |
| Drive Display       | Activity / If Mounted / Off              | número de unidad y pista en pantalla (rojo al escribir) |
| Tape Play/Pause     | –                                        | normalmente la cinta arranca y para sola             |

Los ajustes se guardan en la tarjeta (`Settings/defgenx.C64/`) y se recuperan en el siguiente arranque.

## Solución de problemas

| Qué ves | Qué hacer |
|---|---|
| **«Load error in 'core'» / «General error»** al arrancar el core | Instalación antigua o mezclada. Ejecuta el instalador y responde **a** (sustituir todo), o borra antes `Cores/defgenx.C64/` de la tarjeta. |
| **Imagen negra o que se desplaza tras cambiar un ajuste** | Borra los ajustes guardados: `./install.sh --reset-settings` (Windows: `install.bat -ResetSettings`), o borra `Settings/defgenx.C64/`. |
| **`?DEVICE NOT PRESENT ERROR`** | No hay disco en la unidad: elige uno en *Disk*. Solo existe la unidad 8. Un `.d64` de menos de 174.848 bytes no es una imagen de disco. |
| **El joystick no hace nada** | Pulsa **Start** hasta que aparezca JOYSTICK y **mantén Select** para cambiar de puerto. |
| **Un disco no arrancó solo** | El C64 no estaba en el prompt de BASIC (o *Autostart* está en Off): *Reset* y elige otra vez el disco, o teclea `LOAD"*",8,1` y `RUN`. |
| **El juego va demasiado rápido / la música aguda** | Es un juego NTSC en PAL o al revés: cambia *Video*. |
| **Un juego no puede guardar** | *Write Protect* está activado (vuelve a insertar el disco tras cambiarlo). |
| **Una carpeta de juegos parece vacía** | Son ficheros que el core no carga (`.zip`, `.d71`, …): descomprímelos. |
| **Un disco protegido no carga** | Prueba la versión `.g64`; un `.d64` no puede contener la protección anticopia. |

Al informar de un problema, indica la versión (`version` en `Cores/defgenx.C64/core.json`), los ajustes
cambiados y qué se ve en pantalla.

## Compilación

Requisitos: Quartus Prime Lite 21.1 (Cyclone V 5CEBA4 de la Pocket), o Docker, y Python 3.

```sh
git clone --recursive <este repositorio>
./build.sh            # compila (quartus_sh si está en el PATH; si no, la imagen Docker raetro/quartus) y empaqueta
./build.sh package    # solo empaqueta un src/fpga/output_files/ap_core.rbf existente
```

En Apple Silicon la compilación con Docker usa emulación x86 y es lenta; la imagen necesita unos 15 GB
libres en la máquina virtual de Docker.

La imagen de plataforma `dist/Platforms/_images/c64.bin` es generada: edita `tools/gen_platform_image.py`
y ejecuta `python3 tools/gen_platform_image.py [preview.png]`. Las láminas de teclado se generan con
`python3 tools/gen_keyboard_map.py`.

## Pruebas

```sh
make -C sim           # necesita Icarus Verilog, Python 3 y nvc (VHDL)
```

* `gcr`: la síntesis de pistas D64 → GCR de la FPGA se compara byte a byte con un port de
  `c64_synthesize_gcr_track()` de Main_MiSTer en todas las zonas de velocidad, y el decodificador
  GCR → D64 se prueba con pistas rotadas cualquier número de bits y con una cabecera de sector dañada.
* `hid`: eventos de pulsar/soltar tecla e informes de ratón de `hid_c64`.
* `media`: `c64_media` + `ddram_psram` contra modelos de las órdenes de APF, la PSRAM de la Pocket y el
  C64: carga de PRG con `ioctl_wait`, T64 enviados como el PRG que extrae `tools/t64_to_prg.py`
  (direcciones finales erróneas, entradas desordenadas, sin programa), un D64 montado como G64 idéntico al
  de MiSTer, una pista 1541 escrita en sectores D64, un G64 copiado y reescrito, sectores D81.
* `autostart`: `LOAD"*",8,1` / `RUN` para un disco en el prompt, Shift+Run/Stop para una cinta, nada para
  un disco cambiado durante un juego.
* `osk`: genera el teclado en pantalla y la pantalla de carga en `sim/video/*.png`.
* `video`: `c64_video` alimentado con el VIC-II y `video_sync` de C64_MiSTer (simulado con nvc): tamaños
  exactos de línea y cuadro PAL/NTSC con y sin bordes, y la ventana de 320×200 justo sobre la imagen.

```sh
make -C sim/system    # necesita Verilator 5 y Docker (GHDL convierte el VHDL); unos 6 minutos una vez compilado
```

El core completo (`core_top` con el gestor real de órdenes de APF, `c64_top` y el controlador SDRAM de
C64_MiSTer contra un modelo de SDRAM) arranca hasta `READY.`, carga un PRG, un T64, un CRT y un TAP
elegidos en ejecución y comprueba que funcionan. Qué se convierte o sustituye (en inglés):
[sim/system/README.md](sim/system/README.md).

## Limitaciones conocidas

* Sin probar en una Pocket real: en particular hay que confirmar los tiempos de SDRAM y PSRAM.
* Una unidad (8) en lugar de las dos de MiSTer, y sin OPL2 Sound Expander: con ambas cosas el core
  necesita un 20 % más de lógica de la que tiene la FPGA. Los juegos de dos discos se juegan cambiando el
  disco de la unidad 8.
* Sin 1571 / `.d71`, sin guardado de EasyFlash en el `.crt`. Un `.t64` carga solo su primer programa.
* Sin RS-232 del puerto de usuario ni IEC externo. Los paddles se emulan con un stick del Dock o la
  cruceta (*Pots*).
* El reloj se ajusta una vez al arrancar (lo usa GEOS con el controlador CP-Clock F83).

## Documentación

* [docs/architecture.es.md](docs/architecture.es.md): cómo se sustituyó la estructura de MiSTer, flujo de medios, mapa de ajustes
* [docs/video.es.md](docs/video.es.md): ventanas medidas del VIC-II y modos del escalador
* [docs/input.es.md](docs/input.es.md): controles, traducción de teclado/ratón del Dock, teclado en pantalla

## Créditos y licencia

* [C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer) de Sorgelig y colaboradores: FPGA64 de Peter
  Wendrich, 1541/1581 de darfpga, Sorgelig y Robin Wünderlich, SID de Dar y colaboradores. GPL. Incluido
  sin modificar como submódulo; `c64_top.sv` deriva de su `c64.sv`, `core/c1541_logic.sv` es su
  `c1541_logic.sv` con una placa de RAM de unidad añadida, y `core/cpu_6510.vhd` su `cpu_6510.vhd` con la
  corrección de la comprobación STOP de DolphinDOS. La conversión D64 ↔ GCR sigue
  `support/c64/c64.cpp` de [Main_MiSTer](https://github.com/MiSTer-devel/Main_MiSTer) (GPL).
* [Plantilla de core openFPGA](https://github.com/open-fpga/core-template) de Analogue (`src/fpga/apf`,
  `core_bridge_cmd.v`).
* `psram.sv`, `sound_i2s.sv` y `sync_fifo.sv` de
  [analogue-pocket-utils](https://github.com/agg23/analogue-pocket-utils), de Adam Gastineau (MIT).
* Fuente del teclado en pantalla: [font8x8](https://github.com/dhepper/font8x8), de Daniel Hepper
  (dominio público).

El código específico de Pocket de este repositorio se distribuye bajo GPL (v2 o posterior), como el core
en que se basa: ver [LICENSE](LICENSE). El zip de cada versión la incluye como `C64-LICENSE.txt`. Los
ficheros tomados de otros proyectos conservan su licencia (MIT los de agg23, dominio público la fuente),
indicada al principio de cada uno.
