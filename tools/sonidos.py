#!/usr/bin/env python3
"""Los sonidos, tal como los toca el cartucho jugando con teclas: se apunta cada escritura en el PSG con su instante y pasa a tools/psg_sintesis.py.
Las esperas entre notas son bucles del Z80, asi que se mira 240 veces por segundo en vez de 60.   Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import maquina as Q  # noqa: E402
from escenas import PARTIDAS, juega  # noqa: E402

HZ = 240


def graba(m, desde, hasta, previo=None):
    """Escrituras entre dos direcciones: [(ciclos desde el principio, registro, valor)] y lo que dura."""
    if m.donde != desde:
        assert m.hasta(desde) == desde
    n, t = len(m.sonido()), m.reloj
    assert m.hasta(hasta) == hasta
    s = m.sonido()[n:]
    return [((a - t) & 0xFFFFFFFF, r, v) for a, r, v in s], m.reloj - t


def cuadros(ev, dura, cola=0.15):
    out = [[] for _ in range(int(dura * HZ / Q.HERCIOS) + 1 + int(cola * HZ))]
    for t, r, v in ev:
        out[int(t * HZ / Q.HERCIOS)].append((r, v))
    out[int(dura * HZ / Q.HERCIOS)] += [(8, 0), (9, 0), (10, 0)]
    return out


def capturas():
    o = {}
    m = Q.Maquina()
    m.enciende()
    o["musica_titulo"] = graba(m, 0x414A, 0x414D)
    m = Q.Maquina()
    m.enciende()
    m.cuadros(20)
    m.pulsa("2")
    o["musica_dos_jugadores"] = graba(m, 0x47EA, 0x47F0)
    m = Q.Maquina()
    m.enciende()
    m.cuadros(20)
    m.pulsa("1")
    o["musica_un_jugador"] = graba(m, 0x43C6, 0x43CD)
    m.pulsa()
    m.hasta(Q.NIVEL)
    m.cuadros(10)
    m.pulsa("abajo")
    o["fx_elegir"] = graba(m, 0x445E, 0x4464)
    m.pulsa()
    p = PARTIDAS["nivel2_corta"]
    m = Q.Maquina()
    m.enciende()
    m.empieza(p["nivel"], p["blancas"], p["pausa"])
    m.lleva("b1")
    m.tecla("derecha")
    m.lleva("a1")
    m.pulsa("derecha")
    o["fx_cursor"] = graba(m, 0x4C45, 0x45DD)
    m.pulsa()
    m.hasta(Q.JUGADA)
    m.tecla("espacio")
    o["fx_jugada_mala"] = graba(m, 0x461E, 0x462C)
    m.hasta(Q.JUGADA)
    m.hasta(0x41B0)
    m.cuadros(20)
    m.pulsa("f1")
    o["musica_pista"] = graba(m, 0x4CAB, 0x4C9A)
    m.pulsa()
    m.hasta(Q.JUGADA)
    m.lleva("d3")
    m.pulsa("espacio")
    o["fx_poner_ficha"] = graba(m, 0x4E20, 0x49A2)
    m.pulsa()
    o["fx_girar_ficha"] = graba(m, 0x4E9C, 0x4ECD)
    p = PARTIDAS["pasa_humano"]
    m = Q.Maquina()
    m.enciende()
    m.empieza(p["nivel"], p["blancas"], p["pausa"])
    juega(m, p["jugadas"][:-2])
    m.lleva(p["jugadas"][-2])
    m.tecla("espacio")
    o["fx_pasar"] = graba(m, 0x5361, 0x4542)
    p = PARTIDAS["nivel2_corta"]
    m = Q.Maquina()
    m.enciende()
    m.empieza(p["nivel"], p["blancas"], p["pausa"])
    juega(m, p["jugadas"][:-1])
    m.lleva(p["jugadas"][-1])
    m.tecla("espacio")
    o["musica_victoria"] = graba(m, 0x4F99, 0x4F89)
    p = PARTIDAS["derrota"]
    m = Q.Maquina()
    m.enciende()
    m.empieza(p["nivel"], p["blancas"], p["pausa"])
    juega(m, p["jugadas"][:-1])
    m.lleva(p["jugadas"][-1])
    m.tecla("espacio")
    m.hasta(0x4B3E)
    o["fx_contar_uno"] = graba(m, 0x4C4E, 0x4BD2)
    o["fx_contar_otro"] = graba(m, 0x4C45, 0x4BFA)
    o["musica_derrota"] = graba(m, 0x4F86, 0x4F89)
    m = Q.Maquina()
    m.enciende()
    m.cuadros(20)
    m.en_menu("2", Q.JUGADA)
    o["musica_reloj"] = graba(m, 0x5E22, 0x5B7F)                        # al cumplirse un minuto
    return o


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, (ev, d) in capturas().items():
        c = cuadros(ev, d)
        assert not ps.sonido_mudo(c), n
        print("%-22s %4d escrituras, %5.2f s" % (n, len(ev), d / Q.HERCIOS), flush=True)
        ps.a_mp3(ps.sintetiza(c, HZ, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), 1)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")
