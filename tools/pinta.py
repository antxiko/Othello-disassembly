#!/usr/bin/env python3
"""Las pantallas de Othello dibujadas desde la ROM, sin ejecutar el juego: cada funcion transcribe la rutina que se cita y escribe en una copia de la VRAM.
Quien llama da lo que en el cartucho esta en la RAM: el tablero, el cursor, los numeros. `imagen` la pinta como el TMS9918 en SCREEN 2.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

PAL = [(0, 0, 0), (0, 0, 0), (33, 200, 66), (94, 220, 120), (84, 85, 237), (125, 118, 252), (212, 82, 77), (66, 235, 245), (252, 85, 84),
       (255, 121, 120), (212, 193, 84), (230, 206, 128), (33, 176, 59), (201, 91, 186), (204, 204, 204), (255, 255, 255)]
ARRIBA, ABAJO, VENTANA = 0x7937, 0x79D7, 0x7A77


class Pintor:
    def __init__(self):
        self.v = bytearray(0x4000)

    # -- primitivas ------------------------------------------------------
    def pon(self, a, x):
        """0x424F y 0x7BEF. Las direcciones llevan el bit 14 puesto; la VRAM no lo mira."""
        a &= 0x3FFF
        self.v[a:a + len(x)] = x

    def llena(self, a, n, x):
        self.pon(a, bytes([x]) * n)

    def letra(self, a, c):
        """0x41F9."""
        self.v[a & 0x3FFF] = c

    def texto(self, a, rom, n):
        """0x5D57."""
        self.pon(a, F.trozo(rom, n))

    def lista(self, rom):
        """0x7E09."""
        for c, x in F.lista(rom):
            self.pon(0x7800 + c, x)

    # -- pantallas -------------------------------------------------------
    def titulo(self):
        """0x40DC-0x4131: VRAM a cero, 0x74ED y los sprites de 0x412E."""
        self.v[:] = bytes(0x4000)
        self.pon(0x5900, F.trozo(0x9500, 0x80))
        for t in range(3):
            self.pon(0x4000 + 0x800 * t, F.trozo(0x8D00, 0x800))
            a = 0x6000 + 0x800 * t
            for n, x in ((8, 0x00), (8, 0xF2), (8, 0x12), (8, 0x22), (0xE0, 0x40), (0x200, 0xF0), (0x18, 0x90 if t == 0 else 0xF0), (0xE8, 0x90 if t == 0 else 0xF0)):
                self.llena(a, n, x)
                a += n
            self.pon(a, F.trozo(0x7616, 0x200))
            self.llena(a + 0x200, 0x200, 0x40)
        self.lista(0x7816)
        self.lista(0x80B8)
        self.pon(0x5800, F.trozo(0x570C, 0x100))
        return self

    def limpia(self, hl=None):
        """0x4203: la tabla de nombres. Y un cero de mas (0x4233) en la direccion que traiga HL."""
        self.llena(0x7800, 0x300, 0)
        if hl is not None:
            self.letra(hl, 0)

    def tablero(self):
        """0x760A."""
        self.lista(0x78E0)

    def menu_nivel(self, nivel=1):
        """0x43B3."""
        self.limpia()
        self.texto(0x7871, 0x58C0, 5)
        for i in range(8):
            self.texto(0x78CD + 64 * i, 0x58C0, 5)
            self.letra(0x78D3 + 64 * i, 0x31 + i)
        self.texto(0x786A, 0x5622, 6)
        self.letra(0x788C + 64 * nivel, 0x40)

    def marcadores(self):
        """0x49FB y 0x4A5C: contadores, tablero vacio y las cuatro del centro."""
        self.texto(0x78D7, 0x58B9, 7)
        self.texto(0x7897, 0x58C0, 5)
        for a in (0x797C, 0x7A1C):
            self.pon(a, b"\x002")
        for a in (0x7977, 0x7A17):
            self.texto(a, 0x560B, 3)
        self.fichas([0] * 64)
        for a, c in ((0x798A, 1), (0x79CC, 1), (0x798C, 2), (0x79CA, 2)):
            self.letra(a, c)

    def fichas(self, t):
        """El tablero: 1 blanca, 2 negra, 0 vacia (caracteres 1, 2 y 3)."""
        for i, x in enumerate(t):
            self.letra(0x78C4 + 64 * (i // 8) + 2 * (i % 8), x or 3)

    def menu_color(self, nivel, blancas=False):
        """0x446B."""
        self.tablero()
        self.texto(ARRIBA, 0x560E, 5)
        self.texto(ABAJO, 0x5613, 5)
        self.texto(VENTANA, 0x5622, 6)
        self.marcadores()
        self.texto(0x79F7, 0x58EC, 6)
        self.texto(0x7957, 0x58F2, 6)
        self.letra(0x789D, 0x30 + nivel)
        self.texto(0x7AB8, 0x560E, 5)
        self.texto(0x7AD8, 0x5613, 5)
        self.letra(0x7AD7 if blancas else 0x7AB7, 0x40)

    def partida(self, nivel, blancas=False):
        """0x580B: abajo el color del jugador."""
        self.menu_color(nivel, blancas)
        self.texto(ABAJO, 0x5613 if blancas else 0x560E, 5)
        self.texto(ARRIBA, 0x560E if blancas else 0x5613, 5)
        self.limpia_ventana()

    def dos(self):
        """0x59B0 y 0x47FF."""
        self.tablero()
        self.texto(ARRIBA, 0x560E, 5)
        self.texto(ABAJO, 0x5613, 5)
        self.marcadores()
        self.texto(0x7957, 0x58C5, 7)
        self.texto(0x79F7, 0x58CC, 7)
        self.texto(0x7897, 0x59D2, 5)

    def limpia_ventana(self, desde=0):
        """0x4ADE."""
        for f in range(desde, 4):
            self.llena(VENTANA + 32 * f, 7, 0)

    def mensaje(self, *lineas):
        """Textos de la ventana: (linea, columna, direccion en la ROM, letras)."""
        self.limpia_ventana()
        for f, c, a, n in lineas:
            self.texto(VENTANA + 32 * f + c, a, n)

    def numero(self, a, n):
        """0x4AB7, ya con el numero en decimal."""
        self.pon(a, bytes([0x30 + n // 10 if n > 9 else 0, 0x30 + n % 10]))

    # -- sprites ---------------------------------------------------------
    def recuadro(self, columna, fila):
        """0x71A4: nueve sprites desde el 2; dibujos 20 a 28."""
        for i in range(9):
            self.pon(0x5C08 + 4 * i, bytes([0x17 + 16 * fila + 8 * (i // 3), 0x08 + 16 * columna + 8 * (i % 3), 0x20 + i, 0x0F]))

    def sin_recuadro(self):
        """0x7196: el dibujo D0 en adelante y color D0; se quedan donde estaban."""
        for i in range(9):
            self.v[0x1C0A + 4 * i] = 0xD0 + i
            self.v[0x1C0B + 4 * i] = 0xD0

    def giro(self, columna, fila, paso, a_blanca):
        """0x4E4E: la ficha que se da la vuelta, con dos sprites. `paso` va de 7 a 1."""
        y, x = 0x20 + 16 * fila, 0x10 + 16 * columna
        d, e = (0x0F, 0x01) if a_blanca else (0x01, 0x0F)
        self.pon(0x5C00, bytes([y, x, paso, d, y, x, paso + 7, e]))

    # -- a colores -------------------------------------------------------
    def imagen(self, sprites=True):
        """256 x 192 indices de color, con el orden y el limite de cuatro sprites por linea."""
        v, o = self.v, bytearray(256 * 192)
        for y in range(192):
            t = y // 64 * 0x800
            for c in range(32):
                n = v[0x3800 + 32 * (y // 8) + c]
                p, col = v[t + 8 * n + y % 8], v[0x2000 + t + 8 * n + y % 8]
                for x in range(8):
                    o[256 * y + 8 * c + x] = (col >> 4 if p >> 7 - x & 1 else col & 15) or 1
        if sprites:
            for y in range(192):
                puesto, n = set(), 0
                for i in range(32):
                    sy, sx, d, c = v[0x1C00 + 4 * i:0x1C04 + 4 * i]
                    if sy == 208:
                        break
                    f = (y - sy - 1) & 255
                    if f > 7:
                        continue
                    n += 1
                    if n > 4:
                        break
                    x0 = sx - (32 if c & 0x80 else 0)
                    for x in range(8):
                        q = x0 + x
                        if c & 15 and 0 <= q < 256 and q not in puesto and v[0x1800 + 8 * d + f] >> 7 - x & 1:
                            puesto.add(q)
                            o[256 * y + q] = c & 15
        return bytes(o)
