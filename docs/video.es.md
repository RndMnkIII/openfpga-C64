# Vídeo

[English](video.md) · **Español**

El reloj de vídeo de APF es clk_sys (31,53 MHz en PAL, 32,73 MHz en NTSC), el reloj maestro del propio
C64. El VIC-II genera un píxel cada 4 relojes; `c64_video` lo muestrea 2 relojes después de la caída de
`hblank` y cada 4 a partir de ahí, y marca los otros 3 como `video_skip`.

## Ventanas fijas

`c64_video` recorta una ventana fija de cada cuadro, contada desde los flancos de borrado de `video_sync`
(píxeles desde la caída de `hblank`, líneas desde la caída de `vblank`), así el escalador ve siempre la
misma geometría DE. El estándar y el ajuste de borde se capturan en cada `vsync`.

Cifras medidas con `video_vicII_656x` y `video_sync` de C64_MiSTer, simulados con nvc
(`sim/vic/tb_vic.vhd`, una pantalla de texto con borde y fondo de distinto color):

| Estándar        | Área activa (sin borrado)  | Ventana de imagen 320×200 |
|-----------------|----------------------------|---------------------------|
| PAL (6569)      | 382 × 270                  | x 32–351, y 34–233        |
| NTSC (6567R8)   | 404 × 250                  | x 43–362, y 25–224        |

| Ranura | Modo              | Ventana          | Tamaño  | Aspecto |
|--------|-------------------|------------------|---------|---------|
| 0      | PAL, con borde    | x 0, y 0         | 384×270 | 4:3     |
| 1      | PAL, sin borde    | x 32, y 34       | 320×200 | 3:2     |
| 2      | NTSC, con borde   | x 0, y 0         | 404×250 | 40:33   |
| 3      | NTSC, sin borde   | x 43, y 25       | 320×200 | 6:5     |

Cada línea se muestrea desde la caída de `hblank` hasta el final de la ventana, no hasta la subida de
`hblank`: la ventana PAL con borde mide 384, 2 píxeles más que el área activa de 382, para tener 32 píxeles
de borde a cada lado. El VIC todavía dibuja el borde ahí (su propio borrado empieza 7 píxeles después).
Todos los anchos del escalador son múltiplos de 4, como en otros cores de Pocket: el modo PAL con borde
medía 382 y se informó de que su imagen salía rota en hardware, mientras que el NTSC de 404 iba bien.

Las relaciones de aspecto salen de los relojes de píxel (píxel PAL ≈ 0,94:1, NTSC ≈ 0,75:1). La ranura se
anuncia en el primer reloj con DE bajo tras cada línea (`video_rgb = {8'h00, slot, 13'h0}`). HS es la caída
de `hblank` y VS la subida de `vsync_out`, que nunca comparten reloj.

`sim/video_tb.sv` reproduce la traza del VIC-II en `c64_video` y comprueba, en los cuatro modos, los
píxeles por línea, las líneas por cuadro, la palabra de ranura, que la ventana sin borde no contiene ningún
píxel de borde y que la ventana con borde contiene exactamente 320×200 píxeles de imagen.

## Limitaciones conocidas

* Las relaciones de aspecto no se han probado en una pantalla real.
* NTSC usa siempre los tiempos del 6567R8 (65 ciclos, 263 líneas), como C64_MiSTer.
