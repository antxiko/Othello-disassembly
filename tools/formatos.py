#!/usr/bin/env python3
"""Los datos de Othello (Pony Canyon) leidos de la ROM: textos, letras antiguas, listas de pantalla, notas, libro de aperturas y pesos. Sin PIL ni numpy."""
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(AQUI, "..", "othello.rom"), "rb") as _f:
    ROM = _f.read()


def b(a):
    return ROM[a - 0x4000]


def w(a):
    return b(a) | b(a + 1) << 8


def trozo(a, n):
    return ROM[a - 0x4000:a - 0x4000 + n]


# ---------------------------------------------------------------- casillas: A-1 = 0A, una fila son nueve
def nombre(c):
    f, k = divmod(c - 1, 9)
    return "abcdefgh"[k] + str(f)


def numero(t):
    return 9 * int(t[1]) + "abcdefgh".index(t[0]) + 1


def indice(c):
    """De la numeracion del juego a 0-63."""
    f, k = divmod(c - 1, 9)
    return 8 * (f - 1) + k


# ---------------------------------------------------------------- textos
def texto(a, n):
    return "".join(chr(c) if 32 < c < 127 else " " for c in trozo(a, n))


def letras_antiguas(a, fin):
    """El juego de letras de la otra maquina: 0-9 en 10-19 y A-Z en 1A-33. Lo que esta en ASCII sale entre corchetes."""
    o, dentro = "", False
    for c in trozo(a, fin - a):
        ascii_ = 0x41 <= c <= 0x5A
        if ascii_ != dentro:
            o += "[" if ascii_ else "]"
            dentro = ascii_
        o += chr(c) if ascii_ else chr(65 + c - 0x1A) if 0x1A <= c <= 0x33 else chr(48 + c - 0x10) if 0x10 <= c <= 0x19 else " " if c == 0 else "_"
    return o + ("]" if dentro else "")


def lista(a):
    """0x7E09: [(casilla de pantalla, bytes)] hasta el FF."""
    o = []
    while b(a) != 0xFF:
        n = w(a + 2)
        o.append((w(a), trozo(a + 4, n)))
        a += 4 + n
    return o


# ---------------------------------------------------------------- el libro
def nodo(p, elige):
    """Un punto del libro: [(jugada, siguiente)], o un giro (0x81, 0x82). Si mueve el ordenador solo cuenta la primera."""
    o = []
    while b(p):
        o.append((b(p), w(p + 1)))
        p += 3
        if elige or o[-1][0] & 0x80:
            break
    return o


def gira(c, g):
    """0xA89A."""
    if g & 1:
        c = 0x5A - c
    if g & 2:
        f, k = divmod(c, 9)
        c = k * 9 + f
    return c


DIRS = (-10, -9, -8, -1, 1, 8, 9, 10)


def salida():
    """0x4A78, visto desde las negras: 1 negra, -1 blanca, 0x55 el borde."""
    t = [0x55] * 0x5B
    for f in range(8):
        for c in range(8):
            t[0x0A + 9 * f + c] = 0
    t[0x28] = t[0x32] = -1
    t[0x29] = t[0x31] = 1
    return t


def pon(t, c, yo):
    """0xA7C6: el tablero tras la jugada, o None si no come ninguna."""
    if t[c]:
        return None
    o, n = list(t), 0
    for d in DIRS:
        x = c + d
        while t[x] == -yo:
            x += d
        if t[x] == yo and x != c + d:
            x -= d
            while x != c:
                o[x] = yo
                n += 1
                x -= d
    o[c] = yo
    return o if n else None


def lineas_del_libro(ordenador_abre):
    """Todas las partidas que caben en el libro, con las jugadas del humano legales: (casillas, jugada ilegal del ordenador o None)."""
    out = []

    def anda(p, l, t, yo):
        suyo = (len(l) % 2 == 0) == ordenador_abre                      # le toca al ordenador?
        g = 0
        while p and suyo and b(p) & 0x80:
            g, p = b(p), w(p + 1)
        return p, suyo, g

    def sigue(p, g, l, t, yo):
        p2, suyo, g2 = anda(p, l, t, yo)
        g = g2 or g
        if not p2:
            out.append((l, None))
            return
        n, hay = nodo(p2, suyo), False
        for c, q in n:
            c = gira(c, g)
            u = pon(t, c, yo) if 0x0A <= c <= 0x50 else None
            if u is None:
                if suyo:
                    out.append((l, c))
                    hay = True
                continue
            hay = True
            sigue(q, g, l + [c], u, -yo)
        if not hay:
            out.append((l, None))
    if ordenador_abre:
        for i in range(4):
            c = b(0xBC35 + 3 * i)
            sigue(w(0xBC36 + 3 * i), 0, [c], pon(salida(), c, 1), -1)
    else:
        sigue(0xBC35, 0, [], salida(), 1)
    return out


# ---------------------------------------------------------------- el motor
PESOS = trozo(0x55AC, 17)
ORDEN = list(trozo(0xACBC, 60))                                         # las 60 casillas vacias, en el orden en que se prueban
CLASE = {c: b(0xACF9 + c) for c in ORDEN}
MALAS = list(trozo(0x54C5, 12))


def fuerza(nivel):
    """0x46E8: (jugadas que mira, vacias con final exacto, vacias con ganar o perder). El nivel 1 usa 543E."""
    n = 3 if nivel == 8 else nivel // 2
    return n, n + (9 if nivel == 8 else 8), n + (12 if nivel == 8 else 11)


def mira(nivel, vacias, pista=False):
    """Que hace con esas casillas vacias (0x9DCD-0x9E4A): ('exacto'), ('resultado') o ('medio', jugadas)."""
    n, a, z = (2, 0, 0) if pista else fuerza(nivel)
    if not pista:
        if vacias < 11 or vacias < a:
            return "exacto", vacias
        if vacias < z:
            return "resultado", vacias
        if vacias < PESOS[5]:
            n += 1
            if vacias < PESOS[6]:
                n += 1
    return "medio", n


def porcentaje(fichas, jugada=60):
    """0x4F00: las fichas del jugador por cien, entre el numero de jugada mas tres. Las restas son en BCD y se redondea hacia abajo."""
    resto, n, c = 0, 0, jugada + 3
    while True:
        if resto < c:
            if not fichas:
                return n
            fichas -= 1
            resto += 100
        n += 1
        resto -= c


def comentario(fichas, nivel, jugada=60):
    """0x4F14-0x4F5E."""
    p = porcentaje(fichas, jugada)
    if p == 0x32:
        return "DRAW!"
    if p < 0x21:
        return "POOR!"
    if p < 0x3A:
        return "FAIR!"
    return "VERY GOOD!" if p >= (0x4C if nivel >= 5 else 0x57) else "GOOD!"


def rango(nivel, resultado):
    """0x4F9E, que nadie lee: diez filas de cuatro."""
    return b(0x4F9E + 4 * nivel + resultado)


# ---------------------------------------------------------------- sonidos
def notas(a, pasos):
    """Lo que toca 0x4FC6: [(paso, periodo)] y donde acaba."""
    o = []
    for p in range(pasos):
        if b(a):
            o.append((p, (b(a) & 15) | b(a + 1) << 4))
            a += 1
        a += 1
    return o, a


MUSICAS = {"titulo": (0x5184, 0x5243, 128), "victoria": (0x5079, 0x50D2, 64), "derrota": (0x513E, None, 16), "un_jugador": (0x5156, None, 12),
           "dos_jugadores": (0x516A, None, 8), "pista": (0x5176, None, 8), "reloj": (0x517E, None, 4)}
