#!/usr/bin/env python3
"""Las imagenes fijas, dibujadas desde la ROM con tools/pinta.py: no se ejecuta el juego.   Uso: imagenes.py <carpeta>"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import pinta as P  # noqa: E402
from PIL import Image  # noqa: E402

DIBUJOS = 0x8D00


def a_png(ix, ancho, ruta, escala=2, corte=None):
    im = Image.frombytes("P", (ancho, len(ix) // ancho), bytes(ix))
    im.putpalette([x for q in P.PAL for x in q])
    if corte:
        im = im.crop(corte)
    im.resize((im.width * escala, im.height * escala), Image.NEAREST).save(ruta)


class Lienzo:
    """Un papel de indices de color para las hojas y los esquemas, con las letras y dibujos de la ROM."""

    def __init__(self, ancho, alto, fondo=1):
        self.w, self.h, self.o = ancho, alto, bytearray([fondo]) * (ancho * alto)

    def punto(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.o[y * self.w + x] = c

    def caja(self, x, y, w, h, c):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.punto(i, j, c)

    def dibujo(self, x, y, a, tinta, papel=None, z=1):
        for f in range(8):
            for c in range(8):
                on = F.b(a + f) >> 7 - c & 1
                if on or papel is not None:
                    self.caja(x + c * z, y + f * z, z, z, tinta if on else papel)

    def letras(self, x, y, t, tinta=15, papel=None):
        for i, c in enumerate(t):
            self.dibujo(x + 8 * i, y, DIBUJOS + 8 * ord(c), tinta, papel)

    def guarda(self, ruta, escala=2):
        a_png(self.o, self.w, ruta, escala)


def tablero_en(l, x0, y0, lado=24):
    """Un tablero con sus letras y numeros; devuelve donde cae cada casilla."""
    l.caja(x0 - 16, y0 - 16, 8 * lado + 24, 8 * lado + 24, 2)
    for i in range(9):
        l.caja(x0 + i * lado, y0, 1, 8 * lado + 1, 1)
        l.caja(x0, y0 + i * lado, 8 * lado + 1, 1, 1)
    for i in range(8):
        l.letras(x0 + i * lado + lado // 2 - 3, y0 - 12, "ABCDEFGH"[i])
        l.letras(x0 - 12, y0 + i * lado + lado // 2 - 3, str(i + 1))
    return lambda c: (x0 + ((c - 1) % 9) * lado, y0 + ((c - 1) // 9 - 1) * lado)


def esquema(ruta, dentro, lado=24):
    l = Lienzo(8 * lado + 32, 8 * lado + 32)
    dentro(l, tablero_en(l, 20, 20, lado), lado)
    l.guarda(ruta, 3)


def _fichas_centro(l, donde, lado):
    for c, t in ((0x28, 15), (0x32, 15), (0x29, 1), (0x31, 1)):
        x, y = donde(c)
        l.dibujo(x + lado // 2 - 7, y + lado // 2 - 7, DIBUJOS + 8, t, None, 2)


def orden(l, donde, lado):
    """0xACBC: por que casilla empieza."""
    _fichas_centro(l, donde, lado)
    for i, c in enumerate(F.ORDEN):
        x, y = donde(c)
        l.caja(x + 1, y + 1, lado - 1, lado - 1, (3, 3, 2, 2, 12, 6)[min(5, i // 10)] if i >= 4 else 10)
        t = str(i + 1)
        l.letras(x + lado // 2 - 4 * len(t) + 1, y + lado // 2 - 3, t, 15)


def malas(l, donde, lado):
    """0x54C5 y las cuatro esquinas de 0x5462."""
    _fichas_centro(l, donde, lado)
    for c in F.MALAS + [0x0A, 0x11, 0x49, 0x50]:
        x, y = donde(c)
        l.caja(x + 1, y + 1, lado - 1, lado - 1, 6 if c in F.MALAS else 10)
        l.letras(x + lado // 2 - 3, y + lado // 2 - 3, "X" if c in F.MALAS else "O", 15)


def linea_larga(l, donde, lado):
    """La linea mas larga del libro: impares negras, pares blancas (sin contar las vueltas)."""
    _fichas_centro(l, donde, lado)
    m = max((x[0] for x in F.lineas_del_libro(False)), key=len)
    for i, c in enumerate(m):
        x, y = donde(c)
        t = str(i + 1)
        l.caja(x + 2, y + 5, lado - 3, lado - 9, 15 if i & 1 else 1)
        l.letras(x + lado // 2 - 4 * len(t) + 1, y + lado // 2 - 3, t, 1 if i & 1 else 15)


def victoria(l, donde, lado):
    """La primera de tools/posiciones.json: mueven blancas y ganan en el acto en la O; del nivel 4 en adelante juega en la X (0x9EC8)."""
    import json
    with open(os.path.join(AQUI, "posiciones.json"), encoding="utf-8") as f:
        p = json.load(f)[0]
    for i, v in enumerate(p["tablero"]):
        c = 0x0A + 9 * (i // 8) + i % 8
        x, y = donde(c)
        if v != ".":
            l.dibujo(x + lado // 2 - 7, y + lado // 2 - 7, DIBUJOS + 8, 15 if v == "O" else 1, None, 2)
    for t, c, k in (("O", p["ganan"][0], 10), ("X", p["juega"]["4"], 6)):
        x, y = donde(F.numero(c))
        l.caja(x + 1, y + 1, lado - 1, lado - 1, k)
        l.letras(x + lado // 2 - 3, y + lado // 2 - 3, t, 15)


def caracteres(ruta):
    """Los 256 dibujos de 0x8D00, con los colores que les pone 0x74ED en el tercio de arriba."""
    p = P.Pintor().titulo()
    l = Lienzo(16 * 10 + 26, 16 * 10 + 14, 14)
    for i in range(16):
        l.letras(18 + 10 * i, 2, "0123456789ABCDEF"[i], 1)
        l.letras(2, 13 + 10 * i, "0123456789ABCDEF"[i] + "", 1)
    for n in range(256):
        for y in range(8):
            d, c = p.v[8 * n + y], p.v[0x2000 + 8 * n + y]
            for x in range(8):
                l.punto(18 + 10 * (n % 16) + x, 13 + 10 * (n // 16) + y, (c >> 4 if d >> 7 - x & 1 else c & 15) or 1)
    l.guarda(ruta, 3)


def ficha(ruta):
    """0x4E4E: los siete pasos, de blanca a negra y de negra a blanca."""
    l = Lienzo(7 * 36 + 4, 2 * 36 + 4, 2)
    for fila, a_blanca in enumerate((False, True)):
        for i, paso in enumerate(range(7, 0, -1)):
            x, y = 4 + 36 * i, 4 + 36 * fila
            t, u = (15, 1) if a_blanca else (1, 15)
            l.dibujo(x, y, 0x570C + 8 * (paso + 7), u, None, 4)
            l.dibujo(x, y, 0x570C + 8 * paso, t, None, 4)
    l.guarda(ruta, 2)


def recuadro(ruta):
    l = Lienzo(24 * 4 + 8, 24 * 4 + 8, 2)
    for i in range(9):
        l.dibujo(4 + 32 * (i % 3), 4 + 32 * (i // 3), 0x9500 + 8 * i, 15, None, 4)
    l.guarda(ruta, 2)


RESTOS = [(0x55F0, 0x560B), (0x561A, 0x5622), (0x5628, 0x5634), (0x5634, 0x5642), (0x5642, 0x5665), (0x568E, 0x56A6), (0x56AB, 0x56C0), (0x56DC, 0x56F8), (0x56F8, 0x570C)]


def restos(ruta):
    """Los textos en las letras de la otra maquina, escritos con las de esta."""
    ls = ["".join(c if c not in "[]_" else " " for c in F.letras_antiguas(a, z)).strip() for a, z in RESTOS]
    l = Lienzo(8 * max(map(len, ls)) + 64, 12 * len(ls) + 8)
    for i, t in enumerate(ls):
        l.letras(4, 6 + 12 * i, "%04X" % RESTOS[i][0], 5)
        l.letras(48, 6 + 12 * i, t, 11)
    l.guarda(ruta, 2)


MENSAJES = {"move_now": ((0, 0, 0x560E, 5), (1, 0, 0x58D3, 4), (2, 0, 0x58D7, 4)), "wait": ((1, 0, 0x567C, 6), (2, 1, 0x5673, 6)),
            "try_again": ((1, 2, 0x58E4, 3), (2, 1, 0x58E7, 5)), "player_pass": ((1, 0, 0x58C5, 6), (2, 0, 0x566C, 7)), "cpu_pass": ((1, 0, 0x58F2, 3), (2, 0, 0x566C, 7)),
            "hint": ((1, 1, 0x56A6, 5),), "cancel": ((1, 0, 0x4DA8, 7),), "the_end": ((0, 0, 0x5687, 7),),
            "gana_player": ((0, 0, 0x5687, 7), (2, 0, 0x48BC, 6), (3, 0, 0x48D0, 7)), "gana_cpu": ((0, 0, 0x5687, 7), (2, 0, 0x48BC, 6), (3, 0, 0x48D7, 7)),
            "gana_black": ((0, 0, 0x5687, 7), (2, 0, 0x48BC, 6), (3, 0, 0x48C2, 7)), "gana_white": ((0, 0, 0x5687, 7), (2, 0, 0x48BC, 6), (3, 0, 0x48C9, 7)),
            "empate": ((0, 0, 0x5687, 7), (2, 0, 0x56C7, 4)),
            "poor": ((0, 0, 0x5687, 7), (2, 1, 0x56D5, 5)), "fair": ((0, 0, 0x5687, 7), (2, 1, 0x56CE, 5)), "draw": ((0, 0, 0x5687, 7), (2, 1, 0x56C7, 5)),
            "good": ((0, 0, 0x5687, 7), (2, 1, 0x56C0, 5)), "very_good": ((0, 0, 0x5687, 7), (1, 0, 0x58F8, 4), (2, 1, 0x56C0, 5))}


def ventana(nombre):
    """La ventana de mensajes con uno de sus textos, 56 x 40 puntos."""
    p = P.Pintor().titulo()
    p.tablero()
    p.mensaje(*MENSAJES[nombre])
    return p


def mensajes(ruta):
    l = Lienzo(6 * 76 + 4, 3 * 52 + 4, 5)
    for i, n in enumerate(MENSAJES):
        ix = ventana(n).imagen()
        x0, y0 = 4 + 76 * (i % 6), 4 + 52 * (i // 6)
        for y in range(48):
            for x in range(72):
                l.punto(x0 + x, y0 + y, ix[256 * (143 + y) + 176 + x])
    l.guarda(ruta, 2)


def tabla_rangos(ruta):
    """0x4F9E: diez filas de cuatro numeros que nadie lee."""
    l = Lienzo(8 * 25, 12 * 11 + 6)
    for r in range(4):
        l.letras(56 + 36 * r, 4, ("POOR", "FAIR", "GOOD", "VERY")[r], 14)
    for n in range(10):
        l.letras(4, 16 + 12 * n, "ROW %d" % n, 5)
        for r in range(4):
            v = F.rango(n, r)
            l.letras(60 + 36 * r, 16 + 12 * n, "%d" % (v - 0x10) if v < 0x20 else "%02X" % v, 15 if v < 0x20 else 11)
    l.guarda(ruta, 2)


def main(d):
    os.makedirs(d, exist_ok=True)
    r = lambda n: os.path.join(d, n + ".png")  # noqa: E731
    p = P.Pintor().titulo()
    a_png(p.imagen(), 256, r("pantalla_titulo"))
    a_png(p.imagen(), 256, r("rotulo_othello"), 4, (40, 20, 216, 68))
    p.menu_nivel(1)
    a_png(p.imagen(), 256, r("pantalla_nivel"))
    p.menu_color(5)
    a_png(p.imagen(), 256, r("pantalla_color"))
    a_png(p.imagen(), 256, r("emblema_ponyca"), 6, (172, 0, 256, 24))
    p.partida(5)
    p.mensaje(*MENSAJES["move_now"])
    p.recuadro(1, 1)
    p.texto(0x7A17, 0x5DF4, 3)
    a_png(p.imagen(), 256, r("pantalla_partida"))
    q = P.Pintor().titulo()
    q.dos()
    q.mensaje(*MENSAJES["move_now"])
    q.recuadro(1, 1)
    q.texto(0x7977, 0x5DF4, 3)
    q.pon(0x78B9, b"\x000:00")
    a_png(q.imagen(), 256, r("pantalla_dos_jugadores"))
    esquema(r("orden_de_las_casillas"), orden)
    esquema(r("casillas_que_evita_el_nivel_1"), malas)
    esquema(r("libro_linea_mas_larga"), linea_larga)
    esquema(r("victoria_que_no_coge"), victoria)
    caracteres(r("caracteres"))
    ficha(r("ficha_que_gira_pasos"))
    recuadro(r("recuadro_del_cursor"))
    restos(r("textos_enterrados"))
    mensajes(r("mensajes"))
    tabla_rangos(r("tabla_sin_uso"))
    print(len([x for x in os.listdir(d) if x.endswith(".png")]), "imagenes")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "work/web")
