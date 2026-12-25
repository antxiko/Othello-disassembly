"""Las jugadas del humano: tools/jugador.c, un buscador aparte que no sale de la ROM."""
import ctypes as ct
import hashlib
import os
import subprocess

from maquina import AQUI, GCC, RAIZ

FUENTE = os.path.join(AQUI, "jugador.c")
with open(FUENTE, "rb") as _f:
    DLL = os.path.join(RAIZ, "work", "jugador_%s.dll" % hashlib.md5(_f.read()).hexdigest()[:8])
if not os.path.exists(DLL):
    subprocess.check_call([GCC, "-O3", "-march=native", "-shared", "-o", DLL, FUENTE], env=dict(os.environ, PATH=os.path.dirname(GCC) + os.pathsep + os.environ["PATH"]))
D = ct.CDLL(DLL)
for _n in ("legales", "come"):
    getattr(D, _n).restype = ct.c_uint64
D.legales.argtypes = [ct.c_uint64] * 2
D.come.argtypes = [ct.c_uint64, ct.c_uint64, ct.c_int]
D.elige.argtypes = [ct.c_uint64, ct.c_uint64, ct.c_int, ct.c_int, ct.c_void_p, ct.c_void_p]


def bits(t, v):
    return sum(1 << i for i, x in enumerate(t) if x == v)


def nom(c):
    return "abcdefgh"[c % 8] + str(c // 8 + 1)


def num(t):
    return "abcdefgh".index(t[0]) + 8 * (int(t[1]) - 1)


def legales(t, yo):
    m = D.legales(bits(t, yo), bits(t, -yo))
    return [i for i in range(64) if m >> i & 1]


def pon(t, yo, c):
    f = D.come(bits(t, yo), bits(t, -yo), c)
    o = list(t)
    o[c] = yo
    for i in range(64):
        if f >> i & 1:
            o[i] = yo
    return o


def elige(t, yo, prof=8, exactas=16):
    """(casilla, valor) para `yo` en el tablero t (64 valores 1, -1 y 0)."""
    v = ct.c_int()
    return D.elige(bits(t, yo), bits(t, -yo), prof, exactas, ct.byref(v), None), v.value


def finales(t, yo):
    """El resultado exacto de cada jugada legal, en fichas de diferencia."""
    v, s = ct.c_int(), (ct.c_int * 64)(*([-999] * 64))
    D.elige(bits(t, yo), bits(t, -yo), 1, 64, ct.byref(v), s)
    return {i: s[i] for i in range(64) if s[i] != -999}


def golpe(semilla, vacias):
    """Una posicion al azar en la que el 1 puede ganar en el acto, y las casillas con que lo hace."""
    t = (ct.c_uint64 * 2)()
    c = D.golpe(ct.c_uint(semilla), vacias, t)
    if c < 0:
        return None
    b = [1 if t[0] >> i & 1 else -1 if t[1] >> i & 1 else 0 for i in range(64)]
    g = [x for x in legales(b, 1) if not legales(pon(b, 1, x), 1) and not legales(pon(b, 1, x), -1) and sum(pon(b, 1, x)) > 0]
    return b, g
