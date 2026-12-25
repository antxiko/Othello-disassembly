#!/usr/bin/env python3
"""El cartucho ejecutado: un MSX1 (tools/maquina.c, compilado y manejado con ctypes) con la BIOS de un ordenador japones de verdad, 32 KB
que no se distribuyen (variable MSX_BIOS, o la de la carpeta de abajo).

    m = Maquina(); m.enciende()                  hasta el titulo, con su musica sonando
    m.empieza(nivel=3, blancas=False)            solo con teclas: 1, nivel, color; vuelve cuando el juego pide jugada (m.donde dice donde)
    m.juega("d3")                                el cursor y el espacio; vuelve cuando el ordenador ha contestado
"""
import ctypes as ct
import hashlib
import os
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
with open(os.path.join(RAIZ, "othello.rom"), "rb") as _f:
    ROM = _f.read()
FUENTE = os.path.join(AQUI, "maquina.c")
with open(FUENTE, "rb") as _f:                                         # una por version: puede haber otra en marcha
    DLL = os.path.join(RAIZ, "work", "maquina_%s.dll" % hashlib.md5(_f.read()).hexdigest()[:8])
GCC = r"C:\msys64\mingw64\bin\gcc.exe"
JAPONESA = "FERPECT/FERPECT MSX1/MSX MSX - Firmware/National Matsushita CF-3300 MSX BIOS + BASIC v1.0 (1984)(Matsushita Electric Industrial)(JP)[MSX1.rom].rom"
CICLOS_CUADRO, HERCIOS = 228 * 262, 3579545
TECLAS = {"1": (0, 1), "2": (0, 2), "f1": (6, 5), "f2": (6, 6), "f3": (6, 7), "select": (7, 6), "return": (7, 7), "espacio": (8, 0), "home": (8, 1),
          "izquierda": (8, 4), "arriba": (8, 5), "abajo": (8, 6), "derecha": (8, 7)}
# donde se queda esperando el juego
TITULO, NIVEL, COLOR, JUGADA, PASA, REPETIR, CAMBIAR, FIN = 0x414A, 0x4412, 0x44AE, 0x45B5, 0x4542, 0x5BDE, 0x5D6B, 0x4827
MAL, PIENSA, PENSADO, PONE, DEMO = 0x460C, 0x4749, 0x474C, 0x4996, 0x429F
ESPERAS = (JUGADA, PASA, REPETIR, CAMBIAR)
ESTADO, MUEVE, NEGRAS, BLANCAS, COLUMNA, FILA, NUMERO, NIVEL_V, JUGADA_V, MANDOS = 0xE160, 0xE163, 0xE166, 0xE167, 0xE169, 0xE16A, 0xE170, 0xE174, 0xE097, 0xE1B2


def casilla(t):
    """'d3' -> 0x1F, la numeracion del juego: fila x 9 + columna."""
    return 9 * int(t[1]) + "abcdefgh".index(t[0].lower()) + 1


def nombre(c):
    f, k = divmod(c - 1, 9)
    return "abcdefgh"[k] + str(f)


def bios():
    # bajo make, "~" puede ser otra carpeta: se busca tambien tres por encima del proyecto
    for r in (os.environ.get("MSX_BIOS"), os.path.join(os.path.expanduser("~/Documents"), JAPONESA), os.path.join(RAIZ, "..", "..", "..", JAPONESA)):
        if r and os.path.exists(r):
            with open(r, "rb") as f:
                return f.read()[:0x8000]
    return None


class Z(ct.Structure):
    _fields_ = [(n, ct.c_uint16) for n in ("pc", "sp", "ix", "iy")] + [(n, ct.c_uint8) for n in "a f b c d e h l a2 f2 b2 c2 d2 e2 h2 l2 iff im halt r".split()]
    hl = property(lambda s: s.h << 8 | s.l)
    de = property(lambda s: s.d << 8 | s.e)
    bc = property(lambda s: s.b << 8 | s.c)


class Maquina:
    def __init__(self, rom=None):
        if not os.path.exists(DLL):
            subprocess.check_call([GCC, "-O3", "-march=native", "-shared", "-o", DLL, FUENTE], env=dict(os.environ, PATH=os.path.dirname(GCC) + os.pathsep + os.environ["PATH"]))
        d = self.d = ct.CDLL(DLL)                                      # una maquina por proceso
        v = self._v = lambda n, t: t.in_dll(d, n)                      # noqa: E731
        self.mem, self.vram, self.vr = v("ram", ct.c_uint8 * 65536), v("vram", ct.c_uint8 * 16384), v("vr", ct.c_uint8 * 8)
        self.teclas, self.z, self.psg = v("teclas", ct.c_uint8 * 16), v("z", Z), v("psg", ct.c_uint8 * 16)
        self.visto, self.leido, self.pasos = v("visto", ct.c_uint8 * 65536), v("leido_de", ct.c_uint8 * 65536), v("pasos", ct.c_uint32 * 65536)
        self.mando1, self.mando2 = v("palanca", ct.c_uint8), v("palanca2", ct.c_uint8)
        self._son, self._sont, self._ns = v("sonido", ct.c_uint32 * (1 << 20)), v("sonido_t", ct.c_uint32 * (1 << 20)), v("n_sonido", ct.c_int)
        self._cuadro, self._reloj = v("cuadro", ct.c_int64), v("reloj", ct.c_int64)
        self._para, self._parado = v("para", ct.c_uint8 * 65536), v("parado", ct.c_int)
        b = bios()
        assert b, "hace falta la ROM de una BIOS japonesa de MSX1 (variable MSX_BIOS)"
        ct.memmove(v("bios", ct.c_uint8 * 0x8000), b, 0x8000)
        self.cartucho = v("cartucho", ct.c_uint8 * 0x8000)
        ct.memmove(self.cartucho, rom or ROM, 0x8000)
        d.prepara()
        self.mando1.value = self.mando2.value = 0x3F
        self.donde, self.ve, self.penso = None, None, 0

    cuadro = property(lambda s: s._cuadro.value)
    reloj = property(lambda s: s._reloj.value)

    def w(self, a):
        return self.mem[a] | self.mem[a + 1] << 8

    def cuadros(self, n):
        for _ in range(n if self.ve else 1):
            self.d.corre(1 if self.ve else n)
            if self.ve:
                self.ve(self)

    def hasta(self, *dirs, tope=60000):
        """Corre hasta que toque ejecutar una de esas direcciones (si ya esta en ella, hasta la proxima vez) y devuelve cual, o None."""
        for n in dirs:
            self._para[n] = 1
        n = 0
        while True:
            self.d.corre(1 if self.ve else tope)
            n += 1
            if self._parado.value >= 0 or n >= (tope if self.ve else 1):
                break
            self.ve(self)                                              # la camara mira al acabar cada cuadro
        for a in dirs:
            self._para[a] = 0
        self.donde = self._parado.value if self._parado.value >= 0 else None
        return self.donde

    def pulsa(self, *que):
        """Esas teclas apretadas, y ninguna mas."""
        for i in range(16):
            self.teclas[i] = 0xFF
        for q in que:
            f, b = TECLAS[q]
            self.teclas[f] &= ~(1 << b) & 0xFF

    def guarda(self):
        o = ct.create_string_buffer(self.d.estado(None, 1))
        self.d.estado(o, 1)
        return o, self.donde

    def repone(self, g):
        self.d.estado(g[0], 0)
        self.donde = g[1]

    # ------------------------------------------------------------ menus
    def enciende(self):
        assert self.hasta(ROM[2] | ROM[3] << 8) is not None            # la BIOS encuentra el cartucho y salta a INIT
        ct.memset(self.leido, 0, 65536)                                # el arranque del MSX lee toda la memoria: no cuenta
        ct.memset(self.visto, 0, 65536)
        ct.memset(self.pasos, 0, 4 * 65536)
        self._ns.value = 0
        assert self.hasta(TITULO) is not None

    def suelta(self):
        self.pulsa()
        self.mando1.value = self.mando2.value = 0x3F
        self.cuadros(6)

    def en_menu(self, tecla, *hasta):
        """Una tecla en los menus de nivel y color: apretar, dejar que la lea y soltar."""
        self.pulsa(tecla)
        q = self.hasta(*hasta)
        self.pulsa()
        assert q is not None, tecla
        return q

    def empieza(self, nivel=1, blancas=False, pausa=0):
        """Del titulo a la partida. `pausa`: cuadros de espera antes del ultimo boton; cambian lo que valga R."""
        self.cuadros(20)
        self.en_menu("1", NIVEL)
        self.cuadros(10)
        while self.mem[NIVEL_V] != nivel:
            self.en_menu("abajo", 0x4455)
            self.hasta(NIVEL)
            self.cuadros(4)
        self.en_menu("espacio", COLOR)
        self.cuadros(10)
        if blancas:
            self.en_menu("abajo", 0x57F1)
            self.hasta(COLOR)
            self.cuadros(4)
        self.cuadros(pausa)
        self.en_menu("espacio", 0x44D2)
        return self.sigue()

    def sigue(self):
        """Hasta que el juego vuelva a esperar algo; apunta cuanto ha pensado."""
        self.penso = 0
        while True:
            q = self.hasta(PIENSA, *ESPERAS)
            if q != PIENSA:
                return q
            t = self.reloj
            self.hasta(PENSADO)
            self.penso = self.reloj - t

    # ------------------------------------------------------------ jugar
    def tecla(self, t):
        """Una tecla mientras pide jugada. Hay que esperar a 0x41B0: lo que se pulsa antes de que el juego se ponga a mirar se pierde."""
        self.hasta(0x41B0)
        while self.w(MANDOS):
            self.cuadros(1)
        self.pulsa(t)
        self.hasta(0x45CE)                                             # ya la ha leido
        self.pulsa()

    def lleva(self, cas):
        """El cursor a esa casilla, con las flechas."""
        c = casilla(cas) if isinstance(cas, str) else cas
        f, k = divmod(c - 1, 9)
        k += 1
        for var, meta, menos, mas in ((COLUMNA, k, "izquierda", "derecha"), (FILA, f, "arriba", "abajo")):
            while self.mem[var] != meta:
                self.tecla(menos if self.mem[var] > meta else mas)
                assert self.hasta(JUGADA) == JUGADA

    def juega(self, cas):
        """La jugada entera. Devuelve donde ha parado; MAL si no es legal."""
        self.lleva(cas)
        dos = self.mem[ESTADO] & 2 and self.mem[0xE165] == 1            # el boton del segundo jugador en el teclado es otro
        self.tecla("select" if dos else "espacio")
        q = self.hasta(MAL, PONE)
        if q == MAL:
            self.hasta(JUGADA)
            return MAL
        return self.sigue()

    def boton(self, *hasta):
        self.pulsa("espacio")
        self.hasta(*hasta)
        self.pulsa()

    def pasa(self):
        """El boton cuando toca pasar. Solo vale si el juego lo ha visto antes suelto (0x5FB1)."""
        self.cuadros(5)
        self.pulsa("espacio")
        self.hasta(0x4684)
        self.pulsa()
        return self.sigue()

    # ------------------------------------------------------------ el motor suelto (aqui si se toca la memoria: solo para comprobar)
    def piensa(self, tablero, nivel, presupuesto=0x3000):
        """Pone un tablero (1 el que piensa, -1 el otro) y ejecuta 0x9D38 como en ese nivel. Devuelve la casilla del juego y los ciclos."""
        n = 3 if nivel == 8 else nivel // 2
        for i, v in enumerate(ROM[0x15AC:0x15BD]):
            self.mem[0xE080 + i] = v
        self.mem[0xE08A], self.mem[0xE083], self.mem[0xE084] = n, n + (9 if nivel == 8 else 8), n + (12 if nivel == 8 else 11)
        for i in range(0x5B):
            self.mem[0xE000 + i] = 0x55
        for i, v in enumerate(tablero):
            self.mem[0xE00A + 9 * (i // 8) + i % 8] = v & 255
        self.mem[0xE160] = self.mem[0xE0B2] = self.mem[0xE0B3] = 0
        self.mem[0xE176], self.mem[0xE177] = presupuesto & 255, presupuesto >> 8
        z, vuelta = self.z, 0x609B
        z.iff, z.sp, z.pc = 0, 0xEF00, 0x9D38
        self.mem[0xEF00], self.mem[0xEF01] = vuelta & 255, vuelta >> 8
        t = self.reloj
        assert self.hasta(vuelta) == vuelta
        return self.mem[JUGADA_V], self.reloj - t

    # ------------------------------------------------------------ mirar
    def tablero(self):
        """64 casillas: 1 blanca, 2 negra, 0 vacia, leidas de lo que hay pintado."""
        o = []
        for f in range(8):
            for c in range(8):
                v = self.vram[0x38C4 + 64 * f + 2 * c]
                o.append(v if v in (1, 2) else 0)
        return o

    def motor(self):
        """El tablero del motor: 1, -1 y 0."""
        return [(lambda v: v - 256 if v > 127 else v)(self.mem[0xE00A + 9 * f + c]) for f in range(8) for c in range(8)]

    def sonido(self):
        n = self._ns.value
        return [(self._sont[i], self._son[i] >> 8, self._son[i] & 255) for i in range(n)]

    def pantalla(self, sprites=1):
        o = ct.create_string_buffer(256 * 192)
        self.d.pantalla(o, sprites)
        return o.raw
