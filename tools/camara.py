#!/usr/bin/env python3
"""La camara de los GIF. El cartucho corre con sus teclas; cada vez que va a pintar algo, tools/pinta.py pinta lo mismo desde la ROM en otra VRAM. Los GIF
salen de esa, y cada vez que el juego se para a esperar se comparan las dos VRAM enteras. No se toca la memoria del juego.
"""
import ctypes as ct
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as Q  # noqa: E402
import pinta as P  # noqa: E402


def _bloque(p, m):
    """0x424F: los textos salen de la ROM; de la RAM solo vienen los dos sprites de la ficha y la hora."""
    a, n = m.z.hl, m.z.bc
    if a >= 0xC000:
        p.pon(m.z.de, bytes(m.mem[a:a + n]))
    else:
        p.texto(m.z.de, a, n)


def _ventana(p, m):
    for f in range(m.z.d):
        p.llena(m.z.hl + 32 * f, m.z.b, 0)


def _recuadro(p, m):
    if m.mem[0xE1AB] == 0xD0:
        p.sin_recuadro()
    else:
        p.recuadro(m.mem[0xE1A5] - 0x17, m.mem[0xE1A4] - 0x0B)


# la rutina del juego que va a pintar -> lo que pinta esto
PINTA = {0x4131: lambda p, m: p.titulo(), 0x4203: lambda p, m: p.limpia(m.z.hl), 0x424F: _bloque, 0x41F9: lambda p, m: p.letra(m.z.de, m.z.a),
         0x4AE5: _ventana, 0x7E09: lambda p, m: p.lista(m.z.hl), 0x71A4: _recuadro}
CALMA = (Q.NIVEL, Q.COLOR, Q.JUGADA, Q.PASA, Q.CAMBIAR, Q.PIENSA, Q.REPETIR, 0x49A9, 0x4835)   # aqui no hay nada a medio pintar


class Camara:
    """Se engancha a una Maquina que acaba de llegar al titulo: sus `hasta` y `cuadros` pasan por aqui."""

    def __init__(self, m, graba=True, piensa=30):
        self.m, self.p, self.graba, self.piensa = m, P.Pintor().titulo(), graba, piensa
        self.t, self.saltados, self.cotejos, self.malas, self.pensando, self.ultima = [], 0, 0, [], 0, None
        for a in list(PINTA) + list(CALMA) + [Q.PENSADO, 0x5E74, 0x5ACC]:
            m._para[a] = 1
        m.hasta, m.cuadros = self.hasta, self.cuadros
        self.fijos = set(PINTA) | set(CALMA) | {Q.PENSADO, 0x5E74, 0x5ACC}

    def _mira(self):
        """Un cuadro del MSX. Mientras piensa se guardan solo los `piensa` primeros."""
        if self.pensando:
            self.pensando += 1
            if self.piensa is not None and self.pensando > self.piensa:
                self.saltados += 1
                return
        if self.graba:
            v, r1 = bytes(self.p.v), self.m.vr[1] & 0x40
            if (v, r1) != self.ultima:
                self.ultima = (v, r1)
                b = (ct.c_uint8 * (256 * 192))()
                self.m.d.pantalla_de(b, (ct.c_uint8 * 16384).from_buffer_copy(v), self.m.vr, 1)
                self.t.append((self.m.cuadro - self.saltados, bytes(b)))

    def _paso(self, dirs):
        m = self.m
        for a in dirs:
            m._para[a] = 1
        m.d.corre(1)
        q = m._parado.value
        for a in dirs:
            if a not in self.fijos:
                m._para[a] = 0
        if q < 0:
            self._mira()
            return None
        if q in CALMA:
            self.cotejos += 1
            if bytes(m.vram) != bytes(self.p.v):
                self.malas.append((hex(q), m.cuadro, [hex(i) for i in range(0x4000) if m.vram[i] != self.p.v[i]][:12]))
                self.p.v[:] = bytes(m.vram)
        if q in PINTA:
            PINTA[q](self.p, m)
        if q == 0x5E74:
            self.p.limpia()
        if q in (Q.PIENSA, 0x5AC8):
            self.pensando = 1
        elif q in (Q.PENSADO, 0x5ACC):
            self.pensando = 0
        return q

    def hasta(self, *dirs, tope=60000):
        fin = self.m.cuadro + tope
        while self.m.cuadro < fin:
            q = self._paso(dirs)
            if q in dirs:
                self.m.donde = q
                return q
        self.m.donde = None

    def cuadros(self, n):
        fin = self.m.cuadro + n
        while self.m.cuadro < fin:
            self._paso(())

    def corta(self):
        """Empieza otra toma."""
        t, self.t, self.ultima = self.t, [], None
        return t

    def ahora(self):
        return self.m.cuadro - self.saltados


def gif(t, fin, ruta, corte=None, escala=2, rapido=1, pausa=0):
    """[(cuadro del MSX, indices)] a un GIF al ritmo del MSX: 60 cuadros por segundo, en centesimas acumuladas."""
    from PIL import Image
    ims, ini = [], []
    for c, ix in t:
        im = Image.frombytes("P", (256, 192), ix)
        im.putpalette([x for q in P.PAL for x in q])
        if corte:
            im = im.crop(corte)
        if escala > 1:
            im = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
        if ims and ims[-1].tobytes() == im.tobytes():
            continue
        if ini and c - ini[-1] < 2 * rapido:                           # un GIF no baja de dos centesimas
            ims[-1] = im
            continue
        ims.append(im)
        ini.append(c)
    cs = [round((c - ini[0]) * 100 / 60 / rapido) for c in ini + [fin]]
    dur = [max(2, y - x) * 10 for x, y in zip(cs, cs[1:])]
    dur[-1] += pausa * 10
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=dur, loop=0, optimize=False, disposal=1)
    return len(ims), sum(dur) / 1000
