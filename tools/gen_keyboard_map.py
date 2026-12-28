#!/usr/bin/env python3
"""Keyboard sheets for the PS/2 SNAC keyboard: docs/img/keyboard/*.png (needs Pillow, DejaVu fonts).

The C64 graphic characters are drawn from the core's own character ROM, and which
key gives which one comes from the KERNAL's decode tables; the PS/2 mapping is
that of C64_MiSTer's fpga64_keyboard.vhd."""
import re
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ROMS = ROOT / "src/fpga/C64_MiSTer/rtl/roms"
OUT = ROOT / "docs/img/keyboard"
FONTS = Path("/usr/share/fonts/truetype/dejavu")


def mif(path):
    data, inside = {}, False
    for line in path.read_text(errors="replace").splitlines():
        line = line.split("--")[0].strip()
        if line.startswith("CONTENT"):
            inside = True
            continue
        if not inside:
            continue
        m = re.match(r"\[([0-9A-Fa-f]+)\.\.([0-9A-Fa-f]+)\]\s*:\s*([0-9A-Fa-f]+);", line)
        if m:
            a, b, v = (int(x, 16) for x in m.groups())
            data.update({i: v for i in range(a, b + 1)})
            continue
        m = re.match(r"([0-9A-Fa-f]+)\s*:\s*([0-9A-Fa-f ]+);", line)
        if m:
            a = int(m[1], 16)
            data.update({a + i: int(v, 16) for i, v in enumerate(m[2].split())})
    return data


CHARS = mif(ROMS / "chargen.mif")
KERNAL = mif(ROMS / "std_C64.mif")
# $EB81 / $EBC2 / $EC03: PETSCII per matrix position, plain / SHIFT / C=
TAB = {n: [KERNAL[a - 0xE000 + 0x2000 + i] for i in range(64)]
       for n, a in (("plain", 0xEB81), ("shift", 0xEBC2), ("cbm", 0xEC03))}
assert TAB["plain"][:3] == [0x14, 0x0D, 0x1D] and TAB["plain"][10] == ord("A"), "not the standard KERNAL"


def screencode(p):
    if 0xC0 <= p <= 0xFE:
        return p - 0x80
    if 0xA0 <= p <= 0xBF:
        return p - 0x40
    if 0x60 <= p <= 0x7F:
        return p - 0x20
    return 0x5E if p == 0xFF else p & 0x3F


def font(size, bold=False, mono=False):
    name = "DejaVuSans" + ("Mono" if mono else "") + ("-Bold" if bold else "") + ".ttf"
    return ImageFont.truetype(str(FONTS / name), size)


BG, KEY, EDGE, TXT, DIM = (24, 26, 40), (236, 232, 220), (120, 114, 100), (25, 25, 30), (125, 122, 115)
WHITE, GOLD, BLUE, ORANGE = (240, 240, 240), (240, 200, 80), (40, 90, 190), (185, 90, 10)
C64COL = [(0, 0, 0), (255, 255, 255), (129, 51, 56), (117, 206, 200), (142, 60, 151), (86, 172, 77),
          (46, 44, 155), (237, 241, 113), (142, 80, 41), (85, 56, 0), (196, 108, 113), (74, 74, 74),
          (123, 123, 123), (169, 255, 159), (112, 109, 235), (178, 178, 178)]


def glyph(d, x, y, petscii, scale=4):
    code = screencode(petscii)
    d.rectangle([x - 2, y - 2, x + 8 * scale + 1, y + 8 * scale + 1], fill=(255, 255, 255), outline=(170, 165, 150))
    for row in range(8):
        bits = CHARS[code * 8 + row]
        for col in range(8):
            if bits & (0x80 >> col):
                d.rectangle([x + col * scale, y + row * scale, x + col * scale + scale - 1,
                             y + row * scale + scale - 1], fill=TXT)


def centred(d, box, text, f, fill):
    lines = text.split("\n")
    h = f.size + 4
    y = (box[1] + box[3] - h * len(lines)) / 2
    for line in lines:
        w = d.textlength(line, font=f)
        d.text(((box[0] + box[2] - w) / 2, y), line, font=f, fill=fill)
        y += h


def keycap(d, box, fill=KEY):
    d.rounded_rectangle(box, 10, fill=fill, outline=EDGE, width=3)


def sheet(w, h, title, sub):
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im)
    d.text((40, 28), title, font=font(46, True), fill=WHITE)
    d.text((40, 90), sub, font=font(24), fill=GOLD)
    return im, d


# ---------------------------------------------------------------- C64 keyboard
def c64_sheet(t):
    U = 126
    im, d = sheet(2280, 1090, t["c64_title"], t["c64_sub"])
    # (matrix index or None, width, label)
    rows = [
        [(57, 1, "←"), (56, 1, "1"), (59, 1, "2"), (8, 1, "3"), (11, 1, "4"), (16, 1, "5"), (19, 1, "6"), (24, 1, "7"),
         (27, 1, "8"), (32, 1, "9"), (35, 1, "0"), (40, 1, "+"), (43, 1, "-"), (48, 1, "£"), (None, 1, "CLR\nHOME"),
         (None, 1, "INST\nDEL")],
        [(None, 1.5, "CTRL"), (62, 1, "Q"), (9, 1, "W"), (14, 1, "E"), (17, 1, "R"), (22, 1, "T"), (25, 1, "Y"),
         (30, 1, "U"), (33, 1, "I"), (38, 1, "O"), (41, 1, "P"), (46, 1, "@"), (49, 1, "*"), (54, 1, "↑"),
         (None, 1.5, "RESTORE")],
        [(None, 1, "RUN\nSTOP"), (None, 1, "SHIFT\nLOCK"), (10, 1, "A"), (13, 1, "S"), (18, 1, "D"), (21, 1, "F"),
         (26, 1, "G"), (29, 1, "H"), (34, 1, "J"), (37, 1, "K"), (42, 1, "L"), (45, 1, ":"), (50, 1, ";"),
         (53, 1, "="), (None, 2, "RETURN")],
        [(None, 1, "C="), (None, 1.5, "SHIFT"), (12, 1, "Z"), (23, 1, "X"), (20, 1, "C"), (31, 1, "V"),
         (28, 1, "B"), (39, 1, "N"), (36, 1, "M"), (47, 1, ","), (44, 1, "."), (55, 1, "/"), (None, 1.5, "SHIFT"),
         (None, 1, "CRSR\n↑ ↓"), (None, 1, "CRSR\n← →")],
    ]
    upper = {"1": "!", "2": '"', "3": "#", "4": "$", "5": "%", "6": "&", "7": "'", "8": "(", "9": ")",
             ":": "[", ";": "]", ",": "<", ".": ">", "/": "?", "↑": "π"}
    y = 160
    for r, row in enumerate(rows):
        x = 40
        for idx, w, label in row:
            box = [x, y, x + int(w * U) - 8, y + 150]
            keycap(d, box, KEY if idx is not None else (200, 194, 180))
            if idx is None:
                centred(d, box, label, font(24, True), TXT)
            else:
                d.text((x + 12, y + 8), label, font=font(34, True), fill=TXT)
                if label in upper:
                    d.text((x + 70, y + 8), upper[label], font=font(30), fill=DIM)
                gy = y + 104
                if label in "1234567890":
                    n = int(label)
                    if 1 <= n <= 8:
                        d.rectangle([x + 14, gy, x + 52, gy + 30], fill=C64COL[n - 1], outline=EDGE)
                        d.rectangle([x + 64, gy, x + 102, gy + 30], fill=C64COL[n + 7], outline=EDGE)
                        d.text((x + 16, gy - 26), "CTRL", font=font(15), fill=DIM)
                        d.text((x + 70, gy - 26), "C=", font=font(15, True), fill=ORANGE)
                    else:
                        d.text((x + 14, gy - 4), "CTRL:\nRVS " + ("ON" if n == 9 else "OFF"), font=font(19), fill=DIM)
                else:
                    c, s = TAB["cbm"][idx], TAB["shift"][idx]
                    if c >= 0xA0:
                        glyph(d, x + 14, gy - 6, c)
                        d.text((x + 16, gy - 34), "C=", font=font(17, True), fill=ORANGE)
                    if s >= 0xA0 and label != "↑":
                        glyph(d, x + 70, gy - 6, s)
                        d.text((x + 72, gy - 34), "SHIFT", font=font(13, True), fill=BLUE)
            x += int(w * U)
        y += 160
    # function keys and space
    for i, (a, b) in enumerate((("F1", "F2"), ("F3", "F4"), ("F5", "F6"), ("F7", "F8"))):
        box = [40 + 16 * U + 40, 160 + i * 160, 40 + 16 * U + 190, 310 + i * 160]
        keycap(d, box, (200, 194, 180))
        centred(d, box, a + "\nSHIFT: " + b, font(24, True), TXT)
    box = [40 + 3 * U, 800, 40 + 12 * U, 890]
    keycap(d, box, (200, 194, 180))
    centred(d, box, "SPACE", font(26, True), TXT)
    y = 930
    for line in t["c64_notes"]:
        d.text((40, y), line, font=font(24), fill=WHITE)
        y += 36
    return im


# ---------------------------------------------------------------- PS/2 keyboards
# key: (printed, C64 plain, C64 with SHIFT, width); "" = does nothing
def ps2_rows(lang):
    es = lang == "es"
    letters = lambda s: [(c, c, "", 1) for c in s]
    f = [("Esc", "RUN\nSTOP", "", 1), None] + [(f"F{i}", f"F{i}", "", 1) for i in range(1, 5)] + [None] + \
        [(f"F{i}", f"F{i}", "", 1) for i in range(5, 9)] + [None, ("F9", "↑", "π", 1), ("F10", "=", "", 1),
                                                              ("F11", "RESTORE", "", 1), ("F12", "", "", 1)]
    first = ("º ª", "←", "", 1) if es else ("` ~", "←", "", 1)
    nums = [("1 " + ("!" if es else "!"), "1", "!", 1), ('2 "' if es else "2 @", "2", '"', 1),
            ("3 ·" if es else "3 #", "3", "#", 1), ("4 $", "4", "$", 1), ("5 %", "5", "%", 1),
            ("6 &" if es else "6 ^", "6", "'", 1), ("7 /" if es else "7 &", "7", "&", 1),
            ("8 (" if es else "8 *", "8", "*", 1), ("9 )" if es else "9 (", "9", "(", 1),
            ("0 =" if es else "0 )", "0", ")", 1)]
    tail = [("' ?", "-", "", 1), ("¡ ¿", "+", "", 1)] if es else [("- _", "-", "", 1), ("= +", "+", "", 1)]
    r1 = [first] + nums + tail + [("Backspace", "DEL", "INST", 2)]
    r2 = [("Tab", "C=", "", 1.5)] + letters("QWERTYUIOP")
    r3 = [("Caps Lock", "C= +\nSHIFT", "", 1.75)] + letters("ASDFGHJKL")
    if es:
        r2 += [("` ^", "@", "", 1), ("+ *", "*", "", 1), ("Enter", "RETURN", "", 1.5)]
        r3 += [("Ñ", ":", "[", 1), ("´ ¨", ";", "]", 1), ("Ç", "£", "", 1), ("", "", "", 1.25)]
        r4 = [("Shift", "SHIFT", "", 1.25), ("< >", "", "", 1)] + letters("ZXCVBNM") + \
             [(", ;", ",", "<", 1), (". :", ".", ">", 1), ("- _", "/", "?", 1), ("Shift", "SHIFT", "", 2.75)]
    else:
        r2 += [("[ {", "@", "", 1), ("] }", "*", "", 1), ("\\ |", "£", "", 1.5)]
        r3 += [("; :", ":", "[", 1), ("' \"", ";", "]", 1), ("Enter", "RETURN", "", 2.25)]
        r4 = [("Shift", "SHIFT", "", 2.25)] + letters("ZXCVBNM") + \
             [(", <", ",", "<", 1), (". >", ".", ">", 1), ("/ ?", "/", "?", 1), ("Shift", "SHIFT", "", 2.75)]
    r5 = [("Ctrl", "CTRL", "", 1.25), ("Win", "TAPE\n+ ←↑↓→", "", 1.25), ("Alt", "C=", "", 1.25),
          ("Space" if not es else "Espacio", "SPACE", "", 6.25), ("AltGr", "C=", "", 1.25),
          ("Win", "TAPE\n+ ←↑↓→", "", 1.25), ("Menu" if not es else "Menú", "", "", 1.25), ("Ctrl", "CTRL", "", 1.25)]
    return [f, r1, r2, r3, r4, r5]


def ps2_sheet(lang, t):
    U = 118
    im, d = sheet(2300, 1150, t["ps2_title"][lang], t["ps2_sub"])

    def key(x, y, w, printed, c64, shifted, h=112):
        box = [x, y, x + int(w * U) - 8, y + h - 8]
        keycap(d, box, KEY if c64 else (90, 90, 100))
        d.text((x + 10, y + 6), printed, font=font(19), fill=DIM if c64 else (190, 190, 195))
        if not c64:
            return
        special = len(c64) > 1
        centred(d, [box[0], box[1] + 24, box[2], box[3]], c64, font(20 if special else 40, True),
                BLUE if special else TXT)
        if shifted:
            s = "⇧ " + shifted
            tw = d.textlength(s, font=font(20, True))
            clash = 10 + d.textlength(printed, font=font(19)) + 8 > box[2] - box[0] - tw - 10
            d.text((box[2] - tw - 10, box[3] - 26 if clash else y + 6), s, font=font(20, True), fill=ORANGE)

    y = 160
    for r, row in enumerate(ps2_rows(lang)):
        x = 40
        for k in row:
            if k is None:
                x += U // 2
                continue
            printed, c64, shifted, w = k
            if printed or c64:
                key(x, y, w, printed, c64, shifted)
            x += int(w * U)
        y += 112 if r else 140
    nx = 40 + 15 * U + 40
    nav = [[("Ins", "INST", ""), ("Home", "CLR\nHOME", ""), ("PgUp", "TAPE\nPLAY", "")],
           [("Del" if lang == "us" else "Supr", "DEL", "INST"), ("End" if lang == "us" else "Fin", "=", ""),
            ("PgDn", "↑", "π")]]
    for r, row in enumerate(nav):
        for i, (p, c, s) in enumerate(row):
            key(nx + i * U, 300 + r * 112, 1, p, c, s)
    key(nx + U, 636, 1, "↑", "CRSR\n↑", "")
    for i, (p, c) in enumerate((("←", "CRSR\n←"), ("↓", "CRSR\n↓"), ("→", "CRSR\n→"))):
        key(nx + i * U, 748, 1, p, c, "")
    y = 900
    for line in t["legend"] + [t["ps2_note"][lang]]:
        d.text((40, y), line, font=font(24), fill=WHITE)
        y += 38
    return im


# ---------------------------------------------------------------- combinations
def combo_sheet(t):
    rows = t["combos"]
    im, d = sheet(1700, 190 + 70 * sum(len(g[1]) for g in rows) + 74 * len(rows) + 60, t["combo_title"], t["combo_sub"])
    y = 160
    for group, items in rows:
        d.text((40, y + 14), group, font=font(30, True), fill=GOLD)
        y += 74
        for c64, pc, what in items:
            d.rounded_rectangle([40, y, 1660, y + 60], 8, fill=KEY)
            d.text((60, y + 16), c64, font=font(23, True), fill=TXT)
            d.text((520, y + 16), pc, font=font(23), fill=BLUE)
            d.text((940, y + 16), what, font=font(22, mono=what.startswith("LOAD")), fill=TXT)
            y += 70
    return im


TEXT = {
    "es": {
        "c64_title": "Teclado del Commodore 64",
        "c64_sub": "Cada tecla: sin modificar, con SHIFT y con C= (tecla Commodore). Gráficos tomados de la ROM de caracteres.",
        "c64_notes": ["Gráficos: se ven en el modo de arranque (mayúsculas/gráficos). C= + SHIFT cambia a minúsculas/mayúsculas, y ahí",
                      "SHIFT + letra da la mayúscula en lugar del gráfico. Los cursores ↑ y ← son SHIFT + ↓ / →."],
        "ps2_title": {"es": "Teclado PS/2 español → Commodore 64", "us": "Teclado PS/2 americano → Commodore 64"},
        "ps2_sub": "Grande: lo que recibe el C64. Pequeño gris: lo impreso en tu teclado. ⇧ naranja: con Shift.",
        "legend": ["El mapeo es por posición física, como en MiSTer. F2, F4, F6, F8, cursor ↑ y ← envían SHIFT solos.",
                   "Las teclas oscuras no hacen nada. Teclado numérico: dígitos, + - * / y Enter funcionan."],
        "ps2_note": {"es": "Teclado español: \" está en Shift+2; la comilla ' es Shift+6, & es Shift+7 y * es Shift+8 (o la tecla +).",
                     "us": "Teclado americano: \" está en Shift+2 (no en Shift+'), ' es Shift+6 y & es Shift+7."},
        "combo_title": "Combinaciones útiles del C64",
        "combo_sub": "Columnas: en el C64 · en un teclado PS/2 · para qué sirve",
        "combos": [
            ("Para salir de apuros", [("RUN/STOP", "Esc", "Detiene un programa BASIC o un LIST"),
                                      ("RUN/STOP + RESTORE", "Esc + F11", "Vuelve a BASIC sin apagar"),
                                      ("CTRL (mantenida)", "Ctrl", "Frena el desplazamiento de un listado")]),
            ("Cargar programas", [('LOAD"$",8  y  LIST', '" = Shift+2', "Muestra el directorio del disco"),
                                  ('LOAD"*",8,1  y  RUN', "* = tecla + / ] (ES / US)", "Carga y arranca el primer programa"),
                                  ("SHIFT + RUN/STOP", "Shift + Esc", "Carga y arranca desde cinta"),
                                  ("Cinta: PLAY / STOP", "Win + ↑ / ↓", "Botones del datassette"),
                                  ("Cinta: rebobinar / avanzar", "Win + ← / →", "Botones del datassette")]),
            ("Pantalla y edición", [("SHIFT + CLR/HOME", "Shift + Home", "Borra la pantalla"),
                                    ("CLR/HOME", "Home", "Cursor arriba a la izquierda"),
                                    ("SHIFT + INST/DEL", "Ins", "Abre hueco para insertar"),
                                    ("C= + SHIFT", "Caps Lock", "Cambia mayúsculas/gráficos ↔ minúsculas"),
                                    ("CTRL + 1…8", "Ctrl + 1…8", "Color del texto (8 primeros)"),
                                    ("C= + 1…8", "Tab + 1…8", "Color del texto (8 restantes)"),
                                    ("CTRL + 9 / 0", "Ctrl + 9 / 0", "Vídeo inverso sí / no")]),
        ],
    },
    "en": {
        "c64_title": "Commodore 64 keyboard",
        "c64_sub": "Each key: plain, with SHIFT and with C= (the Commodore key). Graphics taken from the character ROM.",
        "c64_notes": ["Graphics show in the power-on mode (upper case/graphics). C= + SHIFT switches to lower/upper case, where",
                      "SHIFT + letter gives the capital instead of the graphic. Cursor ↑ and ← are SHIFT + ↓ / →."],
        "ps2_title": {"es": "Spanish PS/2 keyboard → Commodore 64", "us": "US PS/2 keyboard → Commodore 64"},
        "ps2_sub": "Large: what the C64 gets. Small grey: what is printed on your keyboard. Orange ⇧: with Shift.",
        "legend": ["Keys map by physical position, as on MiSTer. F2, F4, F6, F8, cursor ↑ and ← send SHIFT on their own.",
                   "Dark keys do nothing. Numeric keypad: digits, + - * / and Enter work."],
        "ps2_note": {"es": "Spanish keyboard: \" is Shift+2; the apostrophe is Shift+6, & is Shift+7 and * is Shift+8 (or the + key).",
                     "us": "US keyboard: \" is Shift+2 (not Shift+'), the apostrophe is Shift+6 and & is Shift+7."},
        "combo_title": "Useful C64 key combinations",
        "combo_sub": "Columns: on the C64 · on a PS/2 keyboard · what it does",
        "combos": [
            ("Getting out of trouble", [("RUN/STOP", "Esc", "Stops a BASIC program or a LIST"),
                                        ("RUN/STOP + RESTORE", "Esc + F11", "Back to BASIC without a reset"),
                                        ("CTRL (held)", "Ctrl", "Slows a scrolling listing")]),
            ("Loading programs", [('LOAD"$",8  then  LIST', '" = Shift+2', "Shows the disk directory"),
                                  ('LOAD"*",8,1  then  RUN', "* = key + / ] (ES / US)", "Loads and starts the first program"),
                                  ("SHIFT + RUN/STOP", "Shift + Esc", "Loads and runs from tape"),
                                  ("Tape: PLAY / STOP", "Win + ↑ / ↓", "Datasette buttons"),
                                  ("Tape: rewind / forward", "Win + ← / →", "Datasette buttons")]),
            ("Screen and editing", [("SHIFT + CLR/HOME", "Shift + Home", "Clears the screen"),
                                    ("CLR/HOME", "Home", "Cursor to the top left"),
                                    ("SHIFT + INST/DEL", "Ins", "Makes room to insert"),
                                    ("C= + SHIFT", "Caps Lock", "Upper case/graphics ↔ lower case"),
                                    ("CTRL + 1…8", "Ctrl + 1…8", "Text colour (first 8)"),
                                    ("C= + 1…8", "Tab + 1…8", "Text colour (other 8)"),
                                    ("CTRL + 9 / 0", "Ctrl + 9 / 0", "Reverse video on / off")]),
        ],
    },
}

OUT.mkdir(parents=True, exist_ok=True)
for lang, t in TEXT.items():
    c64_sheet(t).save(OUT / f"c64_keyboard_{lang}.png")
    ps2_sheet("es", t).save(OUT / f"ps2_spanish_{lang}.png")
    ps2_sheet("us", t).save(OUT / f"ps2_us_{lang}.png")
    combo_sheet(t).save(OUT / f"c64_combos_{lang}.png")
print("written to", OUT)
