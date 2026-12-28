# Instalación del core de Commodore 64 en la Analogue Pocket

[English](INSTALL.md) · **Español**

## 1. Copiar el core a la tarjeta microSD

**La forma fácil:** pon la tarjeta microSD en el ordenador y ejecuta el instalador, desde un clon del
repositorio o por separado tras descargarlo de la página de versiones:

| Sistema       | Ejecutar                                                            |
|---------------|---------------------------------------------------------------------|
| Windows       | doble clic en **`install.bat`** (o `.\install.ps1` en PowerShell)   |
| macOS / Linux | `./install.sh`                                                      |

Busca la tarjeta SD de la Pocket, pide confirmación, copia el core y esta guía y ofrece expulsar la
tarjeta. Opciones: `--dry-run` / `-DryRun` muestra qué se copiaría sin cambiar nada;
`--sd /Volumes/POCKET` / `-SD E:\` indica la tarjeta a mano.

**Nunca sustituye un fichero sin preguntar.** Los ficheros idénticos que ya estén en la tarjeta se saltan.
Por cada uno distinto pregunta `Replace it? [y]es / [N]o / [a]ll / [s]kip all`; Intro conserva el de la
tarjeta. Si se ejecuta sin consola (o en modo de prueba), no sustituye nada y lista las diferencias. Si no
hay un core compilado junto a él, el instalador descarga la última versión de GitHub.

**A mano:** copia el contenido de `defgenx.C64.zip` (o de la carpeta `release/` que genera `./build.sh`) a
la **raíz** de la tarjeta, fusionando con las carpetas existentes:

```
Raíz de la tarjeta SD
├── Assets/
│   └── c64/
│       └── common/              <- aquí van tus .prg .t64 .crt .d64 .g64 .d81 .tap
├── Cores/
│   └── defgenx.C64/
│       ├── c64.rbf_r            <- el bitstream del core
│       ├── core.json  data.json  input.json  interact.json  video.json ...
└── Platforms/
    ├── c64.json
    └── _images/c64.bin          <- la imagen de la plataforma
```

En macOS, copia las carpetas con Finder o `ditto`. No sustituyas las carpetas `Assets`, `Cores` o
`Platforms` existentes: fusiona su contenido. Después expulsa la tarjeta correctamente.

## 2. ROM (no hay que hacer nada)

Las ROM BASIC, KERNAL y de caracteres del C64 y las de la 1541 / 1581 van integradas en el core, como en
MiSTer, así que arranca en BASIC sin ningún otro fichero.

Para usar otro kernal (JiffyDOS, DolphinDOS, SpeedDOS), crea un fichero System ROM como para MiSTer —
BASIC, KERNAL y ROM de la 1541 concatenadas (32 KB, o 48 KB con una ROM de 1541 de 32 KB) —, ponlo en
`Assets/c64/common/` y elígelo en *Core Settings → System ROM*. El C64 se reinicia con él y se vuelve a
cargar en cada arranque. Los juegos de ROM de DolphinDOS y SpeedDOS con ROM de unidad de 32 KB activan
además el cable paralelo rápido entre el C64 y las unidades, y la RAM de unidad que usan esas ROM (en
`$8000`, y una placa de 16 KB en `$4000-$7FFF` como en la Ultimate 64).

## 3. Añadir programas

Copia los ficheros a `Assets/c64/common/` y cárgalos desde *Core Settings*:

| Fichero                  | Ranura        | Después                                               |
|--------------------------|---------------|-------------------------------------------------------|
| `.prg` / `.t64`          | Program       | arranca solo                                          |
| `.crt`                   | Cartridge     | arranca solo                                          |
| `.d64` / `.g64` / `.d81` | Disk          | arranca solo (arranque automático)                    |
| `.tap`                   | Tape          | arranca solo (arranque automático)                    |

El **arranque automático** teclea `LOAD"*",8,1` y `RUN` (para cinta, Shift + Run/Stop) cuando el C64 está
en el prompt de BASIC. Un disco elegido durante un juego («inserta la cara 2») solo se cambia. Con
*Autostart = Off*, teclea las órdenes con el teclado en pantalla (Select): en `LOAD"*",8,1` las comillas
son SHIFT + 2. Con un disco insertado, `LOAD"$",8` y `LIST` muestran su directorio. Los ficheros grandes
muestran una pantalla de carga con el progreso.

* Los discos son **escribibles**: lo que guarda un juego vuelve al fichero de la tarjeta. Haz copias de
  seguridad. Activa *Write Protect* (antes de insertar el disco) para no modificarlo.
* Un `.d64` no puede contener protección anticopia; si un juego no carga desde su `.d64`, busca un `.g64`.
* Un `.t64` carga su primer programa. Para los que contienen varios, `convert-t64.command` / `.bat` (junto
  al instalador) escribe un `.prg` por programa.
* `.d71` no está admitido.

## 4. Arrancar

En la Pocket: *openFPGA → Commodore 64*. La pantalla de BASIC aparece en un segundo.

Ajustes útiles (*Core Settings*):

| Ajuste        | Qué hace                                                  |
|---------------|-----------------------------------------------------------|
| Video         | PAL (mayoría de juegos europeos) o NTSC, con o sin borde  |
| Joystick Port | Puerto 2 (mayoría de juegos) o 1; o mantén Select jugando |
| Autostart     | Carga y ejecuta discos y cintas elegidos en el prompt     |
| Pad Mode      | Joystick (inicial), Keys o Mouse                          |
| Model         | C64 (SID 6581) o C64C (SID 8580)                          |
| Reset         | Como apagar y encender el C64, conservando el cartucho    |
| Turbo         | CPU más rápida; *Smart* arregla juegos como Into the Eagle's Nest |

## Controles

**Start** recorre los modos del mando: **Joystick** (inicial) → **Keys** → **Mouse** → Joystick. Una
etiqueta muestra el modo nuevo durante dos segundos.

| Botón | Joystick | Teclas | Ratón | Teclado en pantalla |
|---|---|---|---|---|
| Cruceta | joystick | cursores | puntero | mueve la selección |
| A | disparo | Espacio | botón izquierdo | pulsa la tecla |
| B | Espacio | Return | botón derecho | cierra |
| X / Y | Return / F1 | F1 / F3 | Espacio / Return | – |
| L / R | Run/Stop / F7 | Run/Stop / F5 | Run/Stop / F1 | – |
| **Select** | teclado; mantener: cambia puerto | teclado | teclado | cierra |

En el teclado en pantalla CTRL, SHIFT y C= son pegajosas: pulsa SHIFT y luego la tecla. En el Dock también
funcionan un teclado y un ratón USB (Esc = Run/Stop, Tab = C=, F11 = Restore).

## Solución de problemas

* **Bloqueado tras cambiar un ajuste:** borra los ajustes guardados: `./install.sh --reset-settings`
  (Windows: `install.bat -ResetSettings`), o borra la carpeta `Settings/defgenx.C64/` de la tarjeta.
* **`?DEVICE NOT PRESENT ERROR`:** no hay disco en la unidad 8; elige uno en *Disk*.
* **El joystick no hace nada:** pulsa Start hasta que ponga JOYSTICK y mantén Select para cambiar de puerto.
* **Un disco no arrancó solo:** el C64 no estaba en el prompt de BASIC: *Reset* y elige otra vez el disco.
* **Velocidad incorrecta o imagen que se desplaza:** el juego es del otro estándar de vídeo: cambia *Video*.
