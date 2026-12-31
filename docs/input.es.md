# Entrada

[English](input.md) · **Español**

## Mandos de la Pocket

| Botón   | Joystick (inicial)   | Teclas      | Ratón            | Teclado visible     |
|---------|----------------------|-------------|------------------|---------------------|
| Cruceta | joystick             | cursores    | mueve el puntero | mueve la selección  |
| A       | disparo              | Espacio     | botón izquierdo  | pulsa la tecla      |
| B       | Espacio              | Return      | botón derecho    | cierra el teclado   |
| X       | Return               | F1          | Espacio          | -                   |
| Y       | F1                   | F3          | Return           | -                   |
| L       | Run/Stop             | Run/Stop    | Run/Stop         | -                   |
| R       | F7                   | F5          | F1               | -                   |
| Select  | muestra el teclado; mantener ~0,6 s: cambia el puerto de joystick | muestra el teclado | muestra el teclado | cierra |
| Start   | -> teclas            | -> ratón    | -> joystick      | -                   |

*Pad Mode*, en los ajustes del core, elige el modo inicial; Start recorre joystick -> teclas -> ratón y una
etiqueta muestra el modo nuevo unos 2 s. El mando 1 es el puerto 2 de joystick salvo que *Joystick Port*
indique el puerto 1 (activa el bit de intercambio de c64.sv); el mando 2 es el otro puerto. Mantener Select
intercambia los puertos sin entrar al menú (etiqueta PORT 1 / PORT 2); una pulsación corta, soltada antes
de ~0,6 s, abre el teclado. Cambiar *Joystick Port* en el menú anula el intercambio. En modo ratón la
cruceta (o un stick analógico del Dock) maneja la emulación del 1351 de C64_MiSTer en el puerto 1. Los
mandos 3 y 4 del Dock son el adaptador de 4 jugadores del puerto de usuario, como en MiSTer.

Unos juegos leen el puerto 1 y otros el 2: mantén Select para intercambiarlos. También funciona desde los
mandos SNAC con botón Select, sea cual sea su asignación.

Cada puerto recibe una sola fuente. El ratón (Dock, PS/2 o modo ratón del mando) va en el puerto 1 y,
mientras esté, ningún mando llega a ese puerto. Con el mando 1 en el puerto 1, los ratones del Dock y PS/2
quedan desconectados. *Pots: No PS/2 Mouse* desconecta el ratón PS/2 sean cuales sean los puertos.

## Teclado en pantalla

Select abre un teclado de 16×5 en la parte inferior de la imagen (`osk.sv`, celdas de 20 píxeles para que
quepa en la ventana de 320). CTRL, SHIFT y C= son pegajosas: se pulsan una vez y luego la tecla, con la que
se sueltan. Las demás se mantienen mientras se mantenga A. Con el teclado visible el joystick queda
desconectado.

Etiquetas de dos letras: `RS` Run/Stop, `RE` Restore, `HM` Clr/Home, `DL` Inst/Del, `IN` Inst, `RT` Return,
`SL` Shift Lock, `CT` CTRL, `SH` Shift, `SP` Espacio, `<-` y `^` las teclas de flecha izquierda y arriba del
C64. La disposición es `LAYOUT` en `tools/gen_osk.py`, que genera `src/fpga/core/osk_layout.svh` y la ROM de
fuente `osk_font.hex` (font8x8 de Daniel Hepper, dominio público, más los glifos de flechas y libra). Vuelve
a ejecutarlo tras editar: `python3 tools/gen_osk.py tools/font8x8_basic.h`.

## Arranque automático

`autostart.sv` evita teclear en la consola. Elegir un disco (unidad 8) o una cinta lo arma durante 8 s; si
el C64 llega al prompt de BASIC en ese tiempo (puede estar aún arrancando), teclea, a través de `hid_c64`:

* disco: `LOAD"*",8,1` Return; cuando vuelve el prompt tras la carga, `RUN` Return. Un programa que arranca
  solo tras la carga y espera una tecla (el «vidas S/N» de un trainer) no recibe `RUN`: solo se teclea si la
  CPU ejecutó el bucle principal del modo directo de BASIC en `$A483` (donde apunta `$0302`) tras la carga;
* cinta: Shift + Run/Stop, que hace que el KERNAL cargue y ejecute el primer programa.

«En el prompt» es la señal `at_prompt` de `c64_top`: la CPU pasa más de 1/16 de una ventana de ~33 ms en el
bucle de espera de teclado del KERNAL en `$E5CD`–`$E5D5`, igual en los kernals estándar, japonés y
DolphinDOS. Un juego nunca lo ejecuta, así que un disco cambiado a mitad de partida solo se inserta. Las
teclas se mantienen ~60 ms (varios barridos del KERNAL), Shift baja antes que la tecla que modifica, y se
espera a que `disk_ready` de la unidad lleve 250 ms en alto desde que se eligió el disco (las teclas se
ignoran mientras se cambia un disco, y `disk_ready` solo cae unos relojes después de insertarlo).
*Autostart = Off* lo desactiva; un reset anula la petición pendiente.

## Teclado y ratón del Dock

El Dock presenta un teclado USB como jugador 3 y un ratón USB como jugador 4 (`cont3/4_key[31:28]` = 4 / 5):

* teclado: `{cont3_joy, cont3_trig}` contiene hasta seis usos HID, `cont3_key[15:8]` el byte de
  modificadores;
* ratón: `cont4_key[15:0]` es un contador de informes, `cont4_joy[15:0]` / `cont4_trig[15:0]` el movimiento
  relativo X / Y (little-endian), `cont4_joy[17:16]` los botones.

`hid_c64` convierte esto, y las teclas generadas por el mando y el teclado en pantalla, en las palabras
`ps2_key` y `ps2_mouse` que produce `hps_io` en MiSTer, de modo que `fpga64_keyboard` y `c1351` de
C64_MiSTer se usan sin cambios:

* Teclado: las teclas mantenidas se comparan con las ya notificadas, un par por reloj; cada diferencia es un
  evento de pulsar o soltar (`ps2_key[10]` conmuta), como mucho uno por milisegundo. Los usos HID se
  traducen a los códigos PS/2 set 2 que conoce fpga64_keyboard, así que la disposición es la de MiSTer:
  Esc = Run/Stop, Tab o Alt = C=, Retroceso = Inst/Del, Inicio = Clr/Home, F11 = Restore, F9 = ↑,
  F10 / Fin = `=`, `` ` `` = ←, `[` = @, `]` = *, `\` = £, Re Pág = play de cinta, Bloq Mayús = Shift Lock.
* Ratón: el movimiento se acumula y se notifica como mucho una vez por milisegundo, ±31 cuentas por informe
  (el 1351 suma 6 bits por informe).

## No admitido

Dos teclas no modificadoras a la vez desde el teclado en pantalla.
