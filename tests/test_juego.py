"""El cartucho ejecutado (tools/maquina.py) contra lo que se cuenta de el. Hace falta la BIOS: sin ella falla. No necesita numpy ni PIL."""
import json
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import camara  # noqa: E402
import formatos as F  # noqa: E402
import jugador as J  # noqa: E402
import maquina as Q  # noqa: E402
import pinta as P  # noqa: E402


def lee(n):
    with open(os.path.join(RAIZ, "tools", n), encoding="utf-8") as f:
        return json.load(f)


PARTIDAS, POSICIONES = {p["nombre"]: p for p in lee("partidas.json")}, lee("posiciones.json")


def bcd(x):
    return int("%x" % x)


def nueva(nivel=2, blancas=False, pausa=3):
    m = Q.Maquina()
    m.enciende()
    return m, m.empieza(nivel, blancas, pausa)


def juega(m, q, jugadas):
    for j in jugadas:
        assert q == (Q.PASA if j == "--" else Q.JUGADA), (j, q)
        q = m.pasa() if j == "--" else m.juega(j)
    return q


def apuntadas(m, n):
    return [F.nombre(m.mem[0xE600 + i]) for i in range(1, n + 1)]


class Partidas(unittest.TestCase):
    """Con teclas y sin tocar la memoria."""

    def _entera(self, nombre, **otro):
        p = dict(PARTIDAS[nombre], **otro)
        m, q = nueva(p["nivel"], p["blancas"], p["pausa"])
        self.assertEqual(juega(m, q, p["jugadas"]), Q.REPETIR, nombre)
        self.assertEqual((bcd(m.mem[Q.NEGRAS]), bcd(m.mem[Q.BLANCAS])), (p["negras"], p["fichas_blancas"]), nombre)
        return m, p

    def test_ganadas_en_cada_nivel(self):
        """Niveles 1 a 8. El 3 se gana con las jugadas del 2; el 5, con las del 4; el 7, con las del 6."""
        for nombre, nivel in (("nivel1", 1), ("nivel2_larga", 2), ("nivel2_larga", 3), ("nivel4", 4), ("nivel4", 5), ("nivel6", 6), ("nivel6", 7), ("nivel8", 8), ("nivel8_blancas", 8),
                              ("nivel2_corta", 2), ("nivel2_corta", 3)):
            m, p = self._entera(nombre, nivel=nivel)
            suyas, otras = p["negras"], p["fichas_blancas"]
            self.assertGreater(*((otras, suyas) if p["blancas"] else (suyas, otras)))
            self.assertEqual(apuntadas(m, len(p["todas"])), p["todas"], (nombre, nivel))

    def test_siempre_contesta_igual(self):
        """Del nivel 2 en adelante, con negras, la espera no cambia nada; en el nivel 1, si."""
        for pausa in (0, 17, 101):
            self._entera("nivel2_corta", pausa=pausa)
        r = set()
        for pausa in range(6):
            m, q = nueva(1, False, pausa)
            for j in ("d3", "e3", "c5"):
                if q == Q.JUGADA and J.num(j) in J.legales(m.motor(), -1):
                    q = m.juega(j)
            r.add(tuple(m.motor()))
        self.assertGreater(len(r), 1)

    def test_primera_del_ordenador(self):
        r = {F.nombre(nueva(2, True, p)[0].mem[0xE601]) for p in range(8)}
        self.assertEqual(r, {"d3", "c4", "f5", "e6"})

    def test_comentarios(self):
        for n, x in (("nivel1", "VERY GOOD!"), ("nivel4", "GOOD!"), ("nivel8", "GOOD!"), ("derrota", "FAIR!"), ("empate", "DRAW!"), ("pobre", "POOR!"), ("nivel2_corta", "VERY GOOD!")):
            p = PARTIDAS[n]
            m, q = nueva(p["nivel"], p["blancas"], p["pausa"])
            juega(m, q, p["jugadas"][:-1])
            m.lleva(p["jugadas"][-1])
            m.tecla("espacio")
            self.assertEqual(m.hasta(0x4F89), 0x4F89)
            t = "".join(chr(c) if c > 32 else " " for i in (1, 2) for c in m.vram[0x3A77 + 32 * i:0x3A7E + 32 * i])
            self.assertEqual(" ".join(t.split()), x, n)
            suyas = p["fichas_blancas"] if p["blancas"] else p["negras"]
            self.assertEqual(F.comentario(suyas, p["nivel"], bcd(m.mem[Q.NUMERO])), x)

    def test_nueve_jugadas_y_el_letrero(self):
        """Dos jugadores: 13-0 en nueve jugadas. En la partida siguiente pone LEVEL donde iba TIME."""
        m = Q.Maquina()
        m.enciende()
        m.cuadros(40)
        q = m.en_menu("2", Q.JUGADA)
        self.assertEqual(bytes(m.vram[0x3897:0x389C]), b"TIME\0")
        self.assertEqual(juega(m, q, "e6 f4 e3 f6 g5 d6 e7 f5 c5".split()), Q.REPETIR)
        self.assertEqual((bcd(m.mem[Q.NEGRAS]), m.mem[Q.BLANCAS]), (13, 0))
        m.cuadros(20)
        for t, h in (("abajo", 0x5BFD), ("espacio", 0x48DE), ("abajo", 0x5DA8), ("espacio", 0x5D7C)):
            if h == 0x5DA8:
                m.hasta(Q.CAMBIAR)
                m.hasta(0x41B0)
            m.pulsa(t)
            m.hasta(h)
            m.pulsa()
            m.cuadros(20)
        m.cuadros(60)
        self.assertEqual(bytes(m.vram[0x3897:0x389C]), b"LEVEL")
        self.assertEqual(bytes(m.vram[0x1597:0x159C]), b"TIME\0")


class Teclas(unittest.TestCase):
    def test_titulo(self):
        for t, h in (("1", Q.NIVEL), ("espacio", Q.NIVEL), ("return", Q.NIVEL), ("f1", Q.NIVEL), ("2", Q.JUGADA), ("select", Q.JUGADA), ("home", Q.JUGADA)):
            m = Q.Maquina()
            m.enciende()
            m.cuadros(30)
            m.pulsa(t)
            self.assertEqual(m.hasta(Q.NIVEL, Q.JUGADA, tope=600), h, t)
        for i in (0, 1):
            for b in (4, 5):
                m = Q.Maquina()
                m.enciende()
                m.cuadros(30)
                (m.mando1, m.mando2)[i].value = 0x3F & ~(1 << b)
                self.assertEqual(m.hasta(Q.NIVEL, Q.JUGADA, tope=600), (Q.NIVEL, Q.JUGADA)[i])

    def _f(self, m, t, *h):
        m.hasta(0x41B0)
        m.pulsa(t)
        q = m.hasta(*h, tope=600)
        m.pulsa()
        m.hasta(Q.JUGADA)
        return q

    def test_pista_y_deshacer(self):
        m, q = nueva(3)
        self.assertEqual(self._f(m, "f1", 0x4C57), 0x4C57)
        self.assertEqual((F.nombre(m.mem[0xE172]), m.w(0xE0B2)), ("d3", 0))    # la pista saca del libro
        self.assertEqual(self._f(m, "f1", 0x4C57, 0x5CAF), 0x5CAF)              # con una a la vista, otra no
        m.juega("d3")
        self.assertEqual(F.nombre(m.mem[0xE602]), "e3")                         # y ya no contesta C-3, la del libro
        self.assertEqual(self._f(m, "f2", 0x4CB6), 0x4CB6)
        self.assertEqual((m.mem[Q.NUMERO], sum(map(abs, m.motor()))), (1, 4))
        m.hasta(0x41B0)
        m.pulsa("f2")
        self.assertEqual((m.hasta(0x4CB6), m.hasta(0x4CC6, 0x5F77)), (0x4CB6, 0x5F77))   # la segunda vez seguida, nada

    def test_del_nivel_4_en_adelante_no_hay(self):
        m, q = nueva(4)
        m.hasta(0x41B0)
        m.pulsa("f1")
        self.assertEqual(m.hasta(0x4C57, 0x4CB6, tope=300), None)

    def test_f3(self):
        m, q = nueva(2)
        m.juega("d3")
        m.hasta(0x41B0)
        m.pulsa("f3")
        self.assertEqual(m.hasta(0x40C1, tope=300), 0x40C1)

    def test_tecla_f_al_pasar(self):
        """El menu de 0x5EA8 no sale aunque se deje F1 apretada un minuto."""
        p = PARTIDAS["pasa_humano"]
        m, q = nueva()
        self.assertEqual(juega(m, q, p["jugadas"][:-1]), Q.PASA)
        m.cuadros(20)
        m.pulsa("f1")
        self.assertIsNone(m.hasta(0x5EA0, 0x5EA8, tope=3600))

    def test_el_mando_repite_y_el_teclado_no(self):
        r = []
        for mando in (False, True):
            m, q = nueva()
            m.hasta(0x41B0)
            m.cuadros(10)
            if mando:
                m.mando1.value = 0x3F & ~8
            else:
                m.pulsa("derecha")
            m.cuadros(90)
            r.append(m.mem[Q.COLUMNA])
        self.assertEqual(r, [2, 8])


class Motor(unittest.TestCase):
    """Aqui si se pone el tablero a mano: Maquina.piensa."""
    @classmethod
    def setUpClass(cls):
        cls.m, _ = nueva()

    def test_final_exacto(self):
        """Con 8 a 10 vacias juega siempre una de las mejores: contra un calculo aparte."""
        import random
        random.seed(11)
        n = 0
        while n < 9:
            t, yo = [0] * 64, -1
            t[27] = t[36] = 1
            t[28] = t[35] = -1
            vac = 8 + n % 3
            while t.count(0) > vac:
                ls = J.legales(t, yo)
                if not ls:
                    yo = -yo
                    ls = J.legales(t, yo)
                    if not ls:
                        break
                t = J.pon(t, yo, random.choice(ls))
                yo = -yo
            t = [v * yo for v in t]
            if t.count(0) != vac or len(J.legales(t, 1)) < 2:
                continue
            c, _ = self.m.piensa(t, (2, 4, 8)[n // 3])
            f = J.finales(t, 1)
            self.assertEqual(f[F.indice(c)], max(f.values()))
            n += 1

    def test_no_coge_la_victoria(self):
        """0x9EC8: el nivel 2 gana en el acto; el 4 juega en otro sitio."""
        for p in POSICIONES[:3]:
            t = [".OX".index(c) for c in p["tablero"]]
            t = [-1 if v == 2 else v for v in t]
            for nivel in (2, 4):
                c, _ = self.m.piensa(t, nivel)
                self.assertEqual(F.nombre(c), p["juega"][str(nivel)])
                self.assertEqual(F.nombre(c) in p["ganan"], nivel == 2)
            q = J.pon(t, 1, J.num(p["ganan"][0]))
            self.assertTrue(sum(q) > 0 and not J.legales(q, 1) and not J.legales(q, -1))


class Pintado(unittest.TestCase):
    """tools/pinta.py contra la VRAM del cartucho, entera."""

    def _igual(self, m, p, que):
        self.assertEqual([hex(i) for i in range(0x4000) if m.vram[i] != p.v[i]], [], que)

    def test_pantallas(self):
        m = Q.Maquina()
        m.enciende()
        p = P.Pintor().titulo()
        self._igual(m, p, "titulo")
        self.assertEqual(p.imagen(), m.pantalla())
        m.cuadros(20)
        m.en_menu("1", Q.NIVEL)
        p.menu_nivel(1)
        self._igual(m, p, "nivel")
        m.cuadros(10)
        m.en_menu("espacio", Q.COLOR)
        p.menu_color(1)
        self._igual(m, p, "color")
        m.cuadros(10)
        m.en_menu("espacio", 0x44D2)
        m.sigue()
        p.partida(1)
        p.mensaje(*((0, 0, 0x560E, 5), (1, 0, 0x58D3, 4), (2, 0, 0x58D7, 4)))
        p.texto(0x7A17, 0x5DF4, 3)
        p.recuadro(1, 1)
        self._igual(m, p, "partida")
        self.assertEqual(p.imagen(), m.pantalla())
        m = Q.Maquina()
        m.enciende()
        m.cuadros(20)
        m.en_menu("2", Q.JUGADA)
        m.hasta(0x41B0)
        p = P.Pintor().titulo()
        p.dos()
        p.mensaje(*((0, 0, 0x560E, 5), (1, 0, 0x58D3, 4), (2, 0, 0x58D7, 4)))
        p.texto(0x7977, 0x5DF4, 3)
        p.recuadro(1, 1)
        self._igual(m, p, "dos jugadores")

    def test_una_partida_con_la_camara(self):
        m = Q.Maquina()
        m.enciende()
        c = camara.Camara(m, graba=False)
        m.empieza(2, False, 3)
        for j in PARTIDAS["nivel2_corta"]["jugadas"]:
            m.juega(j)
        m.donde == Q.REPETIR or m.hasta(Q.REPETIR)
        self.assertGreater(c.cotejos, 60)
        self.assertEqual(c.malas, [])


if __name__ == "__main__":
    unittest.main()
