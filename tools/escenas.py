#!/usr/bin/env python3
"""Los GIF jugados: el cartucho corre con las teclas de tools/partidas.json y cada cuadro lo pinta tools/camara.py desde la ROM. No se toca la memoria.
Mientras el ordenador piensa se deja solo medio segundo.   Uso: escenas.py <carpeta> [escena]
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import maquina as Q  # noqa: E402
from camara import Camara, gif  # noqa: E402

with open(os.path.join(AQUI, "partidas.json"), encoding="utf-8") as _f:
    PARTIDAS = {p["nombre"]: p for p in json.load(_f)}
TABLERO = (8, 24, 176, 184)                                             # el recorte del tablero


def rodaje(graba=True):
    m = Q.Maquina()
    m.enciende()
    return m, Camara(m, graba)


def tecla(m, t, *fin, n=8):
    """Una tecla suelta y corta."""
    m.pulsa(t)
    m.cuadros(n)
    m.pulsa()
    return m.hasta(*fin) if fin else m.cuadros(12)


def juega(m, jugadas):
    q = m.donde
    for j in jugadas:
        q = m.pasa() if j == "--" else m.juega(j)
        assert q != Q.MAL, j
    return q


def partida(nombre, graba=False):
    p = PARTIDAS[nombre]
    m, c = rodaje(graba)
    m.empieza(p["nivel"], p["blancas"], p["pausa"])
    return m, c, p


def menus(g):
    m, c = rodaje()
    m.cuadros(60)
    m.en_menu("1", Q.NIVEL)
    m.cuadros(60)
    for t in ("abajo", "abajo", "abajo", "arriba"):
        tecla(m, t)
        m.cuadros(20)
    m.en_menu("espacio", Q.COLOR)
    m.cuadros(50)
    for t in ("abajo", "arriba"):
        tecla(m, t)
        m.cuadros(40)
    m.en_menu("espacio", 0x44D2)
    m.sigue()
    m.cuadros(60)
    g("menus", c)


def cursor(g):
    m, c, p = partida("nivel2_larga", True)
    c.corta()
    for q in ("e2", "c5", "a1"):
        m.lleva(q)
        m.cuadros(10)
    m.tecla("espacio")                                                  # A-1 no come nada: TRY AGAIN
    m.hasta(Q.JUGADA)
    m.cuadros(40)
    g("jugada_mala", c)


def giro(g):
    m, c, p = partida("nivel8")
    juega(m, p["jugadas"][:9])
    c.graba = True
    m.juega(p["jugadas"][9])
    m.cuadros(20)
    g("ficha_que_gira", c, corte=TABLERO, escala=3)


def pista(g):
    m, c, p = partida("nivel2_larga")
    juega(m, p["jugadas"][:6])
    c.graba = True
    m.hasta(0x41B0)
    m.cuadros(30)
    m.pulsa("f1")
    m.hasta(0x4C57)
    m.pulsa()
    m.hasta(Q.JUGADA)
    m.cuadros(150)
    g("pista", c)


def deshacer(g):
    m, c, p = partida("nivel2_larga")
    juega(m, p["jugadas"][:5])
    c.graba = True
    m.juega(p["jugadas"][5])
    m.hasta(0x41B0)
    m.cuadros(40)
    m.pulsa("f2")
    m.hasta(0x4CB6)
    m.pulsa()
    m.hasta(Q.JUGADA)
    m.cuadros(80)
    g("deshacer", c)


def _corta(nombre):
    def f(g):
        m, c, p = partida(nombre, True)
        c.corta()
        juega(m, p["jugadas"])
        m.donde == Q.REPETIR or m.hasta(Q.REPETIR)
        m.cuadros(120)
        g("corta_" + nombre.replace("_corta", ""), c)
    return f


def recuento(g):
    m, c, p = partida("nivel8")
    juega(m, p["jugadas"][:-1])
    c.graba = True
    juega(m, p["jugadas"][-1:])
    m.donde == Q.REPETIR or m.hasta(Q.REPETIR)
    m.cuadros(90)
    g("recuento", c)


def repeticion(g):
    """PLAY BACK: si, MOVE CHANGE: no, y a la segunda pregunta, si."""
    m, c, p = partida("nivel2_corta")
    juega(m, p["jugadas"])
    m.donde == Q.REPETIR or m.hasta(Q.REPETIR)
    c.graba = True
    m.cuadros(60)
    m.pulsa("abajo")
    m.hasta(0x5BFD)
    m.pulsa()
    m.cuadros(50)
    m.pulsa("espacio")
    m.hasta(0x48DE)
    m.pulsa()
    for n in range(3):
        m.hasta(Q.CAMBIAR)
        m.hasta(0x41B0)
        m.cuadros(50)
        if n == 2:
            m.pulsa("abajo")
            m.hasta(0x5DA8)
            m.pulsa()
            m.cuadros(50)
        m.pulsa("espacio")
        m.hasta(0x5D7C)
        m.pulsa()
    assert m.hasta(Q.JUGADA) is not None
    m.cuadros(90)
    g("repeticion", c)


def pasa_el_jugador(g):
    m, c, p = partida("pasa_humano")
    juega(m, p["jugadas"][:-2])
    c.graba = True
    m.juega(p["jugadas"][-2])
    m.cuadros(80)
    m.pasa()
    m.cuadros(60)
    g("pasa_el_jugador", c)


def nueve(g):
    """Dos jugadores: la partida acaba en nueve jugadas, 13 a 0. Y en la siguiente, "LEVEL" donde iba "TIME" (0x5E59)."""
    m, c = rodaje(False)
    m.cuadros(40)
    m.en_menu("2", Q.JUGADA)
    c.graba = True
    for j in "e6 f4 e3 f6 g5 d6 e7 f5 c5".split():
        m.juega(j)
    m.cuadros(80)
    m.pulsa("abajo")
    m.hasta(0x5BFD)
    m.pulsa()
    m.cuadros(40)
    for t, h in (("espacio", 0x48DE), ("abajo", 0x5DA8), ("espacio", 0x5D7C)):
        m.pulsa(t)
        m.hasta(h)
        m.pulsa()
        m.cuadros(40)
        if h == 0x48DE:
            m.hasta(0x41B0)
    m.cuadros(150)
    g("nueve_jugadas", c)


def pasa_el_ordenador(g):
    m, c, p = partida("nivel2_larga")
    n = p["pasa_cpu"]
    juega(m, p["jugadas"][:n])
    c.graba = True
    juega(m, p["jugadas"][n:n + 1])
    m.cuadros(60)
    g("pasa_el_ordenador", c)


def demostracion(g):
    m, c = rodaje(False)
    assert m.hasta(Q.DEMO, tope=9000) is not None
    m.hasta(Q.PONE)
    c.graba = True
    for _ in range(12):
        m.hasta(Q.PONE)
    m.cuadros(100)
    g("demostracion", c, rapido=2)


def dos(g):
    """Dos jugadores: el teclado mueve a los dos; el reloj corre arriba."""
    m, c = rodaje()
    m.cuadros(40)
    m.en_menu("2", Q.JUGADA)
    for j in ("e6", "f4", "c3", "c4"):
        m.lleva(j)
        m.cuadros(80)
        assert m.juega(j) == Q.JUGADA
    m.cuadros(150)
    g("dos_jugadores", c)


def entera(g):
    m, c, p = partida("nivel8", True)
    juega(m, p["jugadas"])
    m.donde == Q.REPETIR or m.hasta(Q.REPETIR)
    m.cuadros(100)
    g("partida_nivel8", c, escala=1, rapido=6, pausa=300)


ESCENAS = [menus, cursor, giro, pista, deshacer, _corta("nivel2_corta"), pasa_el_jugador, nueve, recuento, repeticion, pasa_el_ordenador, demostracion, dos, entera]


def main(carpeta, sola=None):
    os.makedirs(carpeta, exist_ok=True)
    tot = [0, 0]

    def g(n, c, **k):
        r = gif(c.t, c.ahora(), os.path.join(carpeta, n + ".gif"), **k)
        tot[0] += c.cotejos
        tot[1] += len(c.malas)
        print("%-22s %4d imagenes %6.1f s; %4d cotejos, %d malos %s" % (n, r[0], r[1], c.cotejos, len(c.malas), c.malas[:2]), flush=True)
    for e in ESCENAS:
        if sola is None or e.__name__ == sola:
            e(g)
    print("en total, %d cotejos y %d malos" % tuple(tot))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "work/web", sys.argv[2] if len(sys.argv) > 2 else None)
