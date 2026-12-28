# Arquitectura

[English](architecture.md) · **Español**

Este core es [C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer) con una capa de placa nueva para la
Analogue Pocket. La máquina —todo lo que hay en `rtl/` (FPGA64, 6510, VIC-II, CIA, SID, cartucho, REU,
cinta, unidades 1541/1581)— se usa como submódulo git fijado en `src/fpga/C64_MiSTer`, sin modificar. Se
sustituyen `c64.sv` (el top `emu`) y la estructura de MiSTer en `sys/`, `core/c1541_logic.sv` ocupa el
lugar de `rtl/iec_drive/c1541_logic.sv` ([RAM de la unidad 1541](#ram-de-la-unidad-1541)) y
`core/cpu_6510.vhd` el de `rtl/cpu_6510.vhd` ([comprobación STOP de DolphinDOS](#comprobación-stop-de-dolphindos)).

```
apf_top (Analogue)
└── core_top                      src/fpga/core/core_top.v
    ├── pll_c64 + pll_cfg         74.25 MHz -> clk_sys 31.53 (PAL) / 32.73 (NTSC), clk_sys_90, clk64, clk48
    ├── core_bridge_cmd           gestor de órdenes host/target de Analogue (plantilla, sin cambios)
    ├── c64_media                 ficheros e imágenes de disco mediante órdenes target (hace de ARM)
    │   ├── gcr_synth             pista D64 -> GCR (c64_synthesize_gcr_track de Main_MiSTer)
    │   └── gcr_decode            pista GCR volcada -> sectores D64 (c64_writeGCR de Main_MiSTer)
    ├── ddram_psram               puerto DDRAM de MiSTer sobre la PSRAM de la Pocket (psram.sv de agg23)
    ├── hid_c64                   teclado/ratón del Dock + mando -> palabras ps2_key / ps2_mouse
    ├── autostart                 teclea LOAD"*",8,1 / RUN para un disco o cinta elegido en el prompt
    ├── osk_ctrl / osk_overlay    teclado en pantalla
    ├── c64_video                 salida del VIC-II -> escalador APF (ventanas fijas, selección de ranura)
    ├── sound_i2s                 estéreo de 16 bits -> DAC I2S de la Pocket (agg23, MIT)
    └── c64_top                   la máquina de c64.sv sin hps_io / escalador / HDMI
```

`c64_top.sv` deriva de `c64.sv` y conserva su lógica (cargador de memoria, inyección de PRG y RUN, análisis
de cabeceras de cartucho, REU, unidades, cinta, DigiMax, mezcla de audio), salvo en el caso de un
[PRG sobre un cartucho](#prg-sobre-un-cartucho). Su entrada `status[]` mantiene el mapa de bits de c64.sv,
así que esa lógica se lee igual; `core_top` la construye a partir de los registros del menú. Al actualizar
el submódulo, compara `c64.sv` con la versión de la que se hizo el empalme y traslada los cambios.

## Qué sustituye a la estructura de MiSTer

| MiSTer (ARM + `hps_io`)                          | Pocket                                                    |
|--------------------------------------------------|-----------------------------------------------------------|
| descarga de ficheros (`ioctl_*`)                 | `c64_media` trae la ranura en bloques de 8 KB y los reproduce en los mismos puertos, respetando `ioctl_wait` |
| el ARM carga un G64, o convierte D64 a G64, en DDR3 | `c64_media` copia el G64 / ejecuta `gcr_synth` hacia PSRAM |
| la 1541 lee la imagen por `DDRAM_*`              | `ddram_psram`: palabras de 64 bits como cuatro accesos PSRAM de 16 |
| volcado de pista 1541 (`sd_wr`, 8 KB, lba = media pista) | se escribe en el G64 en el desplazamiento de la pista, o `gcr_decode` lo convierte en sectores D64 |
| sectores 1581 (`sd_rd` / `sd_wr`)                | lectura/escritura de Dataslot de 512 bytes                |
| `img_mounted` / `img_size`                       | exploración de la datatable al arrancar, Dataslot Update (0x008A) al elegir fichero |
| bits `status` del OSD                            | registros de `interact.json` en `0x8000_00xx`             |
| teclado / ratón PS/2                             | informes HID del Dock recodificados por `hid_c64`         |
| joysticks USB                                    | mandos 1-4 de la Pocket                                   |
| reconfiguración del PLL para NTSC                | igual, desde `clk_74a`, con valores K para referencia de 74,25 MHz |

## Medios

Todas las ranuras (`data.json`) son `deferload`, así que APF nunca envía datos a su ritmo: el core pide con
órdenes target exactamente lo que puede consumir. Búferes del bridge: lectura `0x1000_0000`–`0x1000_1FFF`,
escritura `0x1000_4000`–`0x1000_5FFF`. El motor de órdenes corre en `clk_74a` y todo lo demás en `clk_sys`;
las peticiones cruzan como un handshake por conmutación cuyos parámetros se mantienen estables hasta que
vuelve el reconocimiento.

Una escritura de Dataslot (`0x0184`) lee el búfer de escritura una palabra por delante: el sistema de la
Pocket lee `length / 4 + 1` palabras desde `bridgeaddr` y descarta la primera muestra, de modo que la
palabra *w* del fichero recibe lo que el core devuelve en `bridgeaddr + 4(w+1)`. Por eso el puerto bridge
del búfer de escritura devuelve la palabra **anterior** a la direccionada, y `media_tb.sv` lee el bridge
igual. Si se sirviera en la dirección pedida, cada bloque escrito caería 4 bytes antes (se pierde su primera
palabra y se añade la primera del bloque siguiente): sectores D64, pistas G64 y bloques D81 por igual. Otros
cores de Pocket (MacLC_pocket, openfpga-apple2e) midieron lo mismo en hardware; una actualización del
sistema que lo cambie volvería a desplazar las escrituras, cosa que muestra la prueba de ida y vuelta
(guardar, sacar la tarjeta, comparar).

| Ranura | Fichero     | índice ioctl | Tratamiento |
|--------|-------------|--------------|-------------|
| 0      | Program     | `0x01`       | por flujo; c64.sv reinicia, espera al kernal, inyecta el PRG y teclea RUN. Un T64 se envía como PRG (abajo) |
| 1      | Cartridge   | `0x41`       | por flujo (extensión `.CRT`) |
| 2      | Disk        | –            | G64 / D64 / D81 según contenido (abajo), unidad 8 |
| 4      | Tape        | `0xC1`       | se vuelca a SDRAM; lo reproduce el subsistema de cinta |
| 5      | System ROM  | `0x08`       | por flujo: primeros 16 KB a la ROM del C64, el resto a la 1541 |

Un fichero Program es un **T64** si empieza por `C64` y un espacio o `S` (`C64 tape image file`, `C64S tape
file`). El directorio (entradas de 32 bytes desde `$40`, tantas como el mayor de los contadores de `$22` y
`$24`, las que quepan en los primeros 8 KB) da el programa: la entrada de tipo 1 con el desplazamiento de
datos más bajo. Su longitud es fin − inicio, salvo que sea 0 o sobrepase los datos de la entrada siguiente
o el final del fichero, que entonces la limitan (la dirección final suele ser errónea en T64 creados con
herramientas antiguas); `tools/t64_to_prg.py` hace lo mismo. La dirección de carga se envía como los dos
primeros bytes del PRG y luego los datos desde ese desplazamiento.

`core_bridge_cmd` mantiene `dataslot_update` (fichero elegido con el core en marcha) dos ciclos de
`clk_74a`, así que `c64_media` actúa en su flanco de subida. En el puerto de descarga, `ioctl_data` no
cambia hasta que cae `ioctl_wait`: `c64_top` guarda un byte solo en su siguiente `io_cycle`, como espera
`hps_io` de MiSTer.

Un disco es **G64** si empieza por `GCR-1541`, **D81** si mide al menos 819.200 bytes y, si no, **D64**
(35, 40 o 42 pistas según el tamaño). Después:

* G64: se copia byte a byte a PSRAM en `drive * 2 MB`.
* D64: se lee el ID de disco de la pista 18, sector 0 (`$165A2`), se escribe una cabecera G64 (tablas de
  desplazamientos y velocidades para 84 medias pistas, solo pistas enteras) y los sectores de cada pista se
  leen en un Dataslot Read y los convierte `gcr_synth`. El resultado es idéntico byte a byte a la imagen que
  Main_MiSTer construye en DDR3 (`sim/run_media.py` lo comprueba).
* D81: nada que preparar; la 1581 lee sectores bajo demanda.

Entonces `img_mounted` da un pulso con `img_type` 01 (1541) u 11 (1581) y toman el control las unidades de
C64_MiSTer.

Mientras un fichero se transmite o se prepara una imagen (no en D81, que no lo necesita), `loading`,
`load_kind` y `load_pct` controlan la pantalla de carga en `osk_overlay`. El porcentaje evita un divisor:
el trabajo hecho se suma ×100 a un acumulador y, cada vez que alcanza el total, se cuenta un uno por ciento
(BCD) y se resta el total.

### PRG sobre un cartucho

Un PRG o T64 reinicia el C64 y se transmite cuando la CPU lee `$FFCF`, la rutina de entrada del KERNAL a la
que llama el prompt de BASIC; hasta entonces `reset_wait` retiene `ioctl_wait`. Un cartucho que arranca solo
nunca llega ahí, y C64_MiSTer se queda esperando para siempre. Aquí eso bloquearía además a `c64_media`,
que atiende un fichero cada vez: se ignorarían todos los ficheros elegidos después, cartuchos incluidos. Así
que si el prompt no ha llegado 2^27 ciclos de clk_sys (4,2 s) tras el reset, `c64_top` desconecta el
cartucho, reinicia otra vez y el programa se carga. La espera debe superar el arranque más lento: solo la
prueba de RAM del KERNAL original tarda unos 2 s. Un cartucho que arranca BASIC (Epyx FastLoad, Simons'
BASIC) permanece conectado.

### Escritura en la 1541

`c1541_track` de C64_MiSTer escribe por sí mismo una pista modificada en su imagen (aquí PSRAM) y después la
vuelca en segundo plano con `sd_wr` (lba = media pista, 8 KB: longitud de 2 bytes y los bytes GCR).
`c64_media` mantiene `sd_ack` en alto mientras lee ese búfer y luego:

* G64: escribe longitud + 2 bytes en el desplazamiento de la pista según la cabecera de la imagen,
  limitado al tamaño máximo de pista de la cabecera.
* D64: `gcr_decode` recorre la pista dos veces (es circular) bit a bit: una marca de sincronismo son 10 o
  más bits a 1, un bloque de cabecera da el sector y el siguiente bloque de datos son sus 256 bytes. Cada
  sector encontrado se escribe en el fichero en su posición D64. Main_MiSTer escribe la pista entera y
  rellena con ceros los sectores que no encuentra; aquí se dejan intactos.

### RAM de la unidad 1541

Una ROM de unidad de 32 KB en el fichero System ROM (DolphinDOS, SpeedDOS) pone la 1541 en modo de cable
paralelo, `ext_en` en `c1541_multi`. C64_MiSTer añade entonces 8 KB de RAM de unidad en `$8000-$9FFF`, como
el hardware de DolphinDOS. `core/c1541_logic.sv` añade además en ese modo una placa de 16 KB en
`$4000-$7FFF`, como el ajuste «1541 RAM Board» de la Ultimate 64: algunas compilaciones de DolphinDOS 2
guardan ahí sus búferes (la ROM de 1541 del paquete DolphinDOS2 para la U64, "ROM WITH RAM AT $6000"). En
una 1541 de serie esas direcciones solo son espejo de los 2 KB de RAM y las VIA, así que esa versión pisa
la página cero del DOS y no puede leer un directorio. En ese modo desaparecen los espejos de `$4000-$7FFF`;
con una ROM de unidad de 16 KB o la original, la decodificación es la de siempre. El resto del fichero es de
C64_MiSTer: al actualizar el submódulo, compara `rtl/iec_drive/c1541_logic.sv` con la versión indicada al
principio de la copia y traslada los cambios.

### Comprobación STOP de DolphinDOS

La IRQ del KERNAL copia la fila 7 del teclado a `$91` cada 1/60 s; el bit 7 está a cero mientras se pulsa
RUN/STOP. La rutina STOP del KERNAL estándar solo considera pulsado `$7F`, pero el LOAD y SAVE rápidos de
DolphinDOS 2.0 miran únicamente el bit 7 (`BIT $91`). Un programa que borre `$80-$FF` y detenga la IRQ del
KERNAL antes de llamar a SAVE, como el guardado de récords de Wizball+, ve su SAVE interrumpido justo tras
el OPEN, lo que deja un fichero sin cerrar. Un C64 real con DolphinDOS hace lo mismo.

`core/cpu_6510.vhd` cambia ese único caso. Cuando la CPU ejecuta `BIT $91` desde `$E000-$FFFF` con HIRAM
activo (código `$24` leído ahí y `$91` en la dirección siguiente: la ROM kernal o la ROM de un cartucho
Ultimax) y el byte leído en `$0091` es `$00`, la CPU recibe `$80`. `$00` significaría las ocho teclas de la
fila 7 pulsadas a la vez. Todos los valores que produce el teclado, `$7F` incluido, llegan sin cambios, así
que RUN/STOP sigue deteniendo un LOAD o SAVE de DolphinDOS. No se escribe en RAM, y otras lecturas de
`$91`, el código en RAM y el KERNAL estándar (no tiene `BIT $91`) no se ven afectados. El resto del fichero
es de C64_MiSTer: al actualizar el submódulo, compara `rtl/cpu_6510.vhd` con la versión indicada al
principio de la copia y traslada los cambios.

### CPU de unidad compartida

Hay una sola unidad, la 8, que es una 1541 o una 1581 según la imagen montada. Ambas tienen un 6502
y una VIA 6522, así que el port de Pocket construye un único `T65` y una única VIA en
`core/iec_drive.sv` y se los entrega a la unidad activa; la otra queda en reset. Los flancos de reloj
de la VIA y la habilitación de la CPU siguen a la unidad activa, y un cambio de tipo de imagen
reinicia la que entra. Los ficheros de unidad de `core/` son copias de los de MiSTer sin la CPU ni la
VIA. Solo es válido con una única unidad.

## Memoria

La RAM del C64, los cartuchos (`0x200000`), las cintas (`0x400000`) y la REU (`0x1000000`) residen en la
SDRAM de 64 MB de la Pocket, manejada por el `sdram.v` de C64_MiSTer a clk64, que usa los 32 MB bajos. Ese
controlador pone DQM en A12/A11 (así lo cablean las placas SDRAM de MiSTer); la Pocket tiene pines DQM
separados, que llevan los mismos dos bits. El reloj de SDRAM sale como clk64 invertido a través de un
registro DDIO. **Es lo primero que hay que mirar si el C64 se cuelga en hardware.**

Las imágenes G64 de ambas unidades están en la PSRAM `cram0` (2 MB cada una). La PSRAM se usa en su modo
asíncrono por defecto; una palabra DDRAM de 64 bits son cuatro accesos (~0,6 µs), así que una pista entera
se carga en unos 0,65 ms, muy por debajo de los ~2 ms que toleran las protecciones sensibles al tiempo en
un paso de media pista.

### Tiempos frente a las hojas de datos

Los chips de la Pocket ([Analogue: hardware externo](https://www.analogue.co/developer/docs/external-hardware)):
SDRAM AS4C32M16MSA-6BIN (SDRAM móvil de 1,8 V), PSRAM AS1C8M16PL-70BIN (CellularRAM). Alliance no publica
hoja de datos de la SDRAM x16; su hermana x32 AS4C16M32MSA-6 (misma familia de 512 Mb) da los valores
siguientes.

**SDRAM.** clk64 (15,3–15,9 ns) cumple el periodo mínimo de 12 ns de CL2. El chip pide 2,0 ns de setup y
1,0 ns de hold en órdenes, direcciones y datos de escritura, y entrega los datos de lectura con
tAC(CL2) ≤ 6 ns y tOH ≥ 2,5 ns. `core_constraints.sdc` usa 1,5 / 0,8 ns y un retardo mínimo de entrada de
3,2 ns, y su `-hold 1` en el multiciclo de lectura comprueba el hold un periodo de clk64 antes del flanco
en que muestrea `sdram.v`. Reanalizado con los valores de la hoja de datos y el hold en el flanco de
muestreo, las salidas mantienen ≥ 4,7 ns de setup y ≥ 6,6 ns de hold, el setup de lectura ≥ 11 ns, y **el
hold de lectura es de −0,74 ns (esquina lenta) y −3,18 ns (esquina rápida)**: la ventana válida de una
lectura acaba justo antes del flanco de muestreo. Funciona porque las lecturas son de una sola palabra
(ráfaga 1): tras tOH el chip deja de excitar y el bus conserva el último valor hasta que otro lo excita,
varios relojes después. Mover ese flanco requiere un reloj de SDRAM desfasado desde el PLL en vez de clk64
invertido, y hardware donde comprobarlo. `sdram.v` además omite dos pasos de la secuencia de encendido de
la hoja de datos (dos AUTO REFRESH antes del registro de modo y la escritura del registro de modo
extendido); los valores por defecto del chip (excitación máxima, autorrefresco de toda la matriz) son los
que necesita el core.

**PSRAM.** Los límites de `psram.sv` son los de la hoja de datos (tVP 5, tAVS 5, tAVH 2, tCVS 7, tWP 45,
tDW 20, tAW 70, tAA 70 ns), calculados para 33 MHz, así que el clk_sys real solo añade margen; CE# está
bajo durante un acceso (tCEM es 4 µs) y nunca se alcanza la dirección de palabra 3FFFFFh que abre los
registros de configuración. Una lectura muestrea un ciclo de clk_sys después de bajar OE#: la hoja de datos
da 20 ns de OE# a dato válido, así que, con los retardos de los pads de la FPGA, quedan unos pocos ns del
ciclo NTSC de 30,6 ns. Estas rutas son falsas en el SDC, así que el analizador no las comprueba.

**PLL.** El VCO (`pll_vco_div` 2) va a 1135,0 MHz en PAL y 1178,2 MHz en NTSC, dentro de los 600–1600 MHz
de Cyclone V; la parte fraccionaria es 0,643 / 0,934 (rango de Altera 0,05–0,95). clk_sys es 31,52795 MHz
(0,985248 MHz × 32) y 32,72727 MHz (1,0227273 MHz × 32); clk_sys_90 va 4,5 ciclos del contador VCO por
detrás, 90° en ambos estándares. La reconfiguración escribe modo, K e inicio, como c64.sv.

## Relojes

`pll_c64` es el PLL fraccionario reconfigurable de MiSTer adaptado a la referencia de 74,25 MHz: VCO =
74,25 × 7,643140 MHz (÷2 = 567,503 MHz), salidas ÷12 clk48, ÷9 clk64, ÷18 clk_sys y clk_sys_90. NTSC solo
reescribe la K fraccionaria (registro 7) con los valores de `pll_c64.v`, tras la misma estabilización de
150 ms que c64.sv; el C64 se reinicia al cambiar de estándar. El reloj de vídeo de APF es clk_sys;
`video_rgb_clock_90` es una cuarta salida del PLL, ÷18 desplazada 4,5 ciclos de VCO (90°). Debe salir del
PLL: el escalador muestrea el bus de vídeo DDR de 12 bits en sus flancos, y un reloj creado en lógica no
tiene fase fija, lo que destroza toda la imagen.

## Ajustes

Cada entrada de `interact.json` escribe su propio registro; todos se pueden releer, así que APF muestra (y
guarda) lo que tenga el core. El menú admite como mucho 20 entradas, contando ajustes y ranuras de datos
recargables (aquí 5); a partir de ahí la Pocket descarta ajustes, así que hay 15 y `tools/check_json.py`
lo exige.

| Dirección    | Ajuste              | Valores (bits status de c64.sv)                     |
|--------------|---------------------|-----------------------------------------------------|
| `0x80000000` | Reset               | cualquier escritura (pulso status[0])               |
| `0x80000004` | Reset & Detach Cart | cualquier escritura (pulso status[17])              |
| `0x80000008` | Model               | 0 C64, 1 C64C (status[13], [16], [35:34], [45])     |
| `0x8000003C` | Pots                | 0 auto (ratón), 1 paddles, 2 disparo 2/3            |
| `0x8000000C` | Video               | 0 PAL, 1 NTSC, +2 oculta los bordes (c64_video)     |
| `0x80000010` | Joystick Port       | 0 puerto 2, 1 puerto 1 (status[3] = intercambio)    |
| `0x80000014` | Pad Mode            | 0 joystick, 1 ratón, 2 teclas                       |
| `0x80000018` | Second SID          | status[22:20]: 0 off, 1 DE00, 2 D420, 3 D500, 4 DF00 |
| `0x8000001C` | Autostart           | 0 off, 1 on (autostart.sv)                          |
| `0x80000020` | REU                 | status[54:53]                                       |
| `0x80000024` | Write Protect       | status[76]                                          |
| `0x8000002C` | Palette             | status[84:82]                                       |
| `0x80000030` | Drive Display       | status[86:85]: 0 actividad, 1 si hay imagen, 3 off  |
| `0x80000034` | Tape Play/Pause     | cualquier escritura (pulso status[7])               |
| `0x80000038` | Turbo               | [1:0] status[47:46]: 0 off, 1 C128, 2 smart; [3:2] status[49:48]: 2x/3x/4x |

Los bits no listados conservan los valores por defecto de c64.sv (todos 0): System ROM cargable, cable
paralelo en Auto, unidades activas al montar un disco, autoejecución de PRG, reproducción automática de
cinta.

## No portado

**Una unidad.** MiSTer construye dos, cada una 1541 y 1581 a la vez, más un OPL2. En el 5CEBA4 de la Pocket
serían ~21.800 ALM de 18.480: `c64_top.sv` construye `iec_drive` con `DRIVES(1)` (unidad 8; los puertos
`sd_*` de la 9 se leen inactivos) y sin OPL3. `c64_media` sigue gestionando una segunda unidad (ranura 3),
como muestra la prueba de medios, por si una unidad más pequeña le dejara sitio.

El RS-232 del puerto de usuario (UP9600 / VIC-1011), el IEC externo, el guardado de
EasyFlash (`ioctl_upload`), la entrada ADC de cinta, todos los programas de un `.t64` salvo el primero
(`convert-t64` / `tools/t64_to_prg.py` los extrae todos en un ordenador) y la vista de depuración DDRAM
superpuesta de la unidad quedan anulados en `c64_top.sv` / `core_top.v`.
