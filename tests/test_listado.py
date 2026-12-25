"""Lo que el reensamblado no puede cazar. Sin numpy ni PIL ni BIOS: solo la ROM y el listado."""
import collections
import hashlib
import json
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


ASM, NOTAS = lee("src", "othello.asm"), lee("src", "othello.notes")
INS = [(int(m.group(2), 16), re.sub(r"\s+", " ", m.group(1).strip()), ";" in m.group(3))
       for m in re.finditer(r"^\t(?!def[bwms])([^;\n]+?)\s*;([0-9a-f]{4})(.*)$", ASM, re.M)]
POR_DIR = {a: t for a, t, _ in INS}
DATOS = [(int(a, 16), int(b, 16)) for a, b in re.findall(r"^D 0x([0-9A-F]{4}) 0x([0-9A-F]{4})", NOTAS, re.M)]


def donde(texto):
    return [a for a, t, _ in INS if t == texto]


class Listado(unittest.TestCase):
    def test_la_rom(self):
        self.assertEqual(hashlib.sha256(F.ROM).hexdigest(), "7aa7ab5c3aed315748005e63c43f7e63f2d19bd6305d746a2423c79b983cd0a2")
        self.assertEqual((F.ROM[:2], F.w(0x4002), F.b(0x400F)), (b"AB", 0x4010, 0x5A))

    def test_mitad_comentada(self):
        self.assertEqual(len(INS), 8843)
        self.assertGreaterEqual(sum(c for _, _, c in INS), len(INS) // 2)

    def test_las_llamadas_tienen_nombre(self):
        """Todas menos una: la del limite de tiempo sin uso (0x5A76), que cae en mitad de una instruccion."""
        self.assertEqual(re.findall(r"call (?:n?[zc],|p[oe]?,|m,)?L_[0-9A-F]{4}", ASM), ["call L_4754"])

    def test_notas_en_su_sitio(self):
        d = [int(x, 16) for x in re.findall(r"^C 0x([0-9A-F]{4})", NOTAS, re.M)]
        self.assertEqual([hex(x) for x in d if x not in POR_DIR], [])
        self.assertEqual([hex(x) for x, n in collections.Counter(d).items() if n > 1], [])

    def test_ni_un_byte_sin_explicar(self):
        dueno = bytearray(0x8000)
        for k, a, b in json.loads(lee("work", "othello.trace.json"))["blocks"]:
            if k == "c":
                dueno[a - 0x4000:b - 0x4000] = b"\x01" * (b - a)
        self.assertEqual(sum(dueno), 16447)
        for a, b in DATOS:
            self.assertFalse(any(dueno[a - 0x4000:b - 0x4000]), hex(a))
            dueno[a - 0x4000:b - 0x4000] = b"\x02" * (b - a)
        self.assertEqual(dueno.count(0), 0)

    def test_sin_restos_de_otros(self):
        for r in [("src", "othello.notes"), ("Makefile",), ("LICENSE",)] + [("tools", x) for x in (
                "pinta.py", "camara.py", "imagenes.py", "escenas.py", "maquina.py", "maquina.c", "jugador.c", "jugador.py", "sonidos.py", "formatos.py")]:
            t = lee(*r).lower()
            for x in ("butamaru", "hal lab", "shougi", "renju", "picot", "consola"):
                self.assertNotIn(x, t, r)


class Textos(unittest.TestCase):
    def test_traducciones(self):
        """Cada original, letra a letra en su direccion; con *, en el juego de letras antiguo."""
        n = collections.Counter()
        for ln in lee("tools", "traducciones.tsv").splitlines():
            a, o, es, en = ln.split("\t")
            self.assertTrue(es.strip() and en.strip(), ln)
            for i, c in enumerate(o):
                v = F.b(int(a.rstrip("*"), 16) + i)
                if a.endswith("*"):
                    c = 0 if c == " " else 0x1A + ord(c) - 65 if c.isalpha() else 0x10 + int(c) if c.isdigit() else v
                    self.assertEqual(v, c, ln)
                elif c != " ":
                    self.assertEqual(v, ord(c), ln)
            n[a.endswith("*")] += 1
        self.assertEqual((n[False], n[True]), (53, 27))

    def test_la_firma(self):
        t = [bytes(x).decode() for _, x in F.lista(0x80B8)]
        self.assertEqual(t, [";1983 TSUKUDA ORIGINAL", "COPYRIGHT;1985 BY PONY INC."])


class Hechos(unittest.TestCase):
    """Lo que se cuenta del juego, contra las instrucciones."""

    def test_el_nivel_se_mira_en_seis_sitios(self):
        self.assertEqual(donde("ld a,(0e174h)"), [0x4480, 0x45B8, 0x46E8, 0x4741, 0x4F38, 0x5F88])

    def test_fuerza_de_cada_nivel(self):
        self.assertEqual([F.fuerza(n) for n in range(2, 9)], [(1, 9, 12), (1, 9, 12), (2, 10, 13), (2, 10, 13), (3, 11, 14), (3, 11, 14), (3, 12, 15)])
        self.assertEqual([F.mira(8, v) for v in (30, 25, 24, 18, 17, 15, 14, 12, 11, 10)],
                         [("medio", 3), ("medio", 3), ("medio", 4), ("medio", 4), ("medio", 5), ("medio", 5), ("resultado", 14), ("resultado", 12), ("exacto", 11), ("exacto", 10)])

    def test_el_corte_al_reves(self):
        """0x9EC8 es ret nc; en los otros tres sitios donde se decide lo mismo, ret c."""
        self.assertEqual([POR_DIR[a] for a in (0x9EC8, 0x9F87, 0x9FFF, 0xA0B6, 0xAC6D)], ["ret nc", "ret c", "ret c", "ret c", "ret c"])
        for a in (0x9EC4, 0x9F83, 0x9FFB, 0xA0B2):
            self.assertEqual((POR_DIR[a], POR_DIR[a + 2]), ("cp 080h", "ld a,040h"))

    def test_boton_del_dos(self):
        """Cinco giros llevan el espacio al bit 5; en el segundo jugador hay cuatro y llega HOME."""
        self.assertEqual([POR_DIR[a] for a in range(0x7CA6, 0x7CB0, 2)], ["sla a"] * 5)
        self.assertEqual([POR_DIR[a] for a in range(0x7CF4, 0x7CFC, 2)] + [POR_DIR[0x7CFC]], ["sla a"] * 4 + ["and 020h"])

    def test_candado_del_reloj(self):
        self.assertEqual([POR_DIR[a] for a in (0x4E04, 0x4E07, 0x4E08)][1], "xor a")

    def test_direcciones_mal(self):
        """TIME, el puntero y A-1 a 0x1D00 de su sitio."""
        self.assertEqual([POR_DIR[a] for a in (0x5E59, 0x5EFC, 0x5F05, 0x5FB9, 0x5FC3)], ["ld de,0%04xh" % (x + 0x1D00) for x in (0x7897, 0x7AD7, 0x7AB7, 0x7A17, 0x7977)])

    def test_orden_de_casillas(self):
        self.assertEqual(len(set(F.ORDEN)), 60)
        self.assertEqual([F.nombre(c) for c in F.ORDEN[:4] + F.ORDEN[-4:]], ["a1", "h1", "a8", "h8", "b2", "g2", "b7", "g7"])
        self.assertEqual(sorted(F.nombre(c) for c in F.MALAS), ["a2", "a7", "b1", "b2", "b7", "b8", "g1", "g2", "g7", "g8", "h2", "h7"])

    def test_el_libro(self):
        a, b = F.lineas_del_libro(False), F.lineas_del_libro(True)
        self.assertEqual((len(a), max(len(x[0]) for x in a)), (58, 18))
        self.assertEqual((len(b), max(len(x[0]) for x in b)), (40, 23))
        self.assertEqual([x for x in a + b if x[1] is not None], [])    # ni una jugada ilegal del ordenador

    def test_musicas_encajan(self):
        fines = {}
        for n, (v1, v2, p) in F.MUSICAS.items():
            for v in (v1, v2):
                if v:
                    fines[v] = F.notas(v, p)[1]
        self.assertEqual(fines, {0x5079: 0x50D2, 0x50D2: 0x513E, 0x513E: 0x5156, 0x5156: 0x516A, 0x516A: 0x5176, 0x5176: 0x5184, 0x517E: 0x5184, 0x5184: 0x5243, 0x5243: 0x5313})

    def test_sin_llamar(self):
        """A los restos de src/othello.entries no los nombra ninguna instruccion de fuera de ellos."""
        r = [int(ln.split()[0], 16) for ln in lee("src", "othello.entries").splitlines() if "resto sin llamar" in ln]
        nom = dict(re.findall(r"^L 0x([0-9A-F]{4}) (\S+)", NOTAS, re.M))
        dentro = {n for a, n in nom.items() if n.startswith("resto")}
        actual, malos = "", []
        for ln in ASM.splitlines():
            m = re.match(r"^(\w+):", ln)
            if m:
                actual = m.group(1) if not m.group(1).startswith("L_") else actual
            m = re.match(r"^\t(?:call|jp|jr|djnz) (?:\w+,)?(\w+)", ln)
            if m and m.group(1) in dentro and not actual.startswith(("resto", "limite")):    # 0x5A64-0x5A88 cuelga de un bit que nadie enciende
                malos.append((actual, ln.strip()))
        self.assertGreater(len(r), 40)
        self.assertEqual(malos, [])


if __name__ == "__main__":
    unittest.main()
