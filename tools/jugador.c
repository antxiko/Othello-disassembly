/* Un jugador de Othello para ganar al del cartucho: alfa-beta sobre dos mapas de 64 bits. No sale de la ROM: solo sirve para elegir las
   jugadas del humano y para comprobar los finales del juego contra el resultado exacto. Casilla 0 = A-1, 7 = H-1, 63 = H-8. */
#include <stdint.h>
#include <string.h>
#include <stdlib.h>
typedef uint64_t u64;
#define EXP __declspec(dllexport)
#define N(x) __builtin_popcountll(x)
#define NOA 0xFEFEFEFEFEFEFEFEull
#define NOH 0x7F7F7F7F7F7F7F7Full
static u64 mueve(u64 p, int d) { switch (d) { case 0: return p << 1 & NOA; case 1: return p >> 1 & NOH; case 2: return p << 8; case 3: return p >> 8; case 4: return p << 9 & NOA; case 5: return p >> 9 & NOH; case 6: return p << 7 & NOH; default: return p >> 7 & NOA; } }
EXP u64 legales(u64 yo, u64 el) { u64 v = ~(yo | el), r = 0; for (int d = 0; d < 8; d++) { u64 x = mueve(yo, d) & el; for (int k = 0; k < 5; k++) x |= mueve(x, d) & el; r |= mueve(x, d) & v; } return r; }
EXP u64 come(u64 yo, u64 el, int c) { u64 r = 0, p = 1ull << c; for (int d = 0; d < 8; d++) { u64 x = mueve(p, d) & el, s = 0; while (x) { s |= x; x = mueve(x, d); if (x & yo) { r |= s; break; } x &= el; } } return r; }
static const u64 ESQ = 0x8100000000000081ull, EQUIS = 0x0042000000004200ull;
static u64 vecinos(u64 p) { u64 r = 0; for (int d = 0; d < 8; d++) r |= mueve(p, d); return r; }
static int valor(u64 yo, u64 el) {
    u64 v = ~(yo | el); int s = 0, k;
    s += 12 * (N(legales(yo, el)) - N(legales(el, yo))) + 4 * (N(vecinos(el) & v) - N(vecinos(yo) & v)) + 90 * (N(yo & ESQ) - N(el & ESQ));
    static const int e[4] = {0, 7, 56, 63}, x[4] = {9, 14, 49, 54}; static const int c1[4] = {1, 6, 48, 55}, c2[4] = {8, 15, 57, 62};
    for (k = 0; k < 4; k++) if (v >> e[k] & 1) { s -= 35 * ((int)(yo >> x[k] & 1) - (int)(el >> x[k] & 1)); s -= 12 * ((int)(yo >> c1[k] & 1) - (int)(el >> c1[k] & 1) + (int)(yo >> c2[k] & 1) - (int)(el >> c2[k] & 1)); }
    return s;
}
static u64 nodos;
static int final(u64 yo, u64 el, int a, int b, int paso) {
    u64 m = legales(yo, el), v; nodos++;
    if (!m) return paso ? N(yo) - N(el) : -final(el, yo, -b, -a, 1);
    int l[34], nota[34], n = 0, i, j, mejor = -65; int vac = 64 - N(yo | el);
    for (v = m; v; v &= v - 1) { int c = __builtin_ctzll(v), t = 0; if (vac > 6) { u64 f = come(yo, el, c); t = N(legales(el & ~f, yo | f | 1ull << c)) * 4 - ((ESQ >> c & 1) ? 20 : 0); }
        for (i = n++; i > 0 && nota[i - 1] > t; i--) { nota[i] = nota[i - 1]; l[i] = l[i - 1]; } nota[i] = t; l[i] = c; }
    for (j = 0; j < n; j++) { u64 f = come(yo, el, l[j]); int t = -final(el & ~f, yo | f | 1ull << l[j], -b, -a, 0); if (t > mejor) { mejor = t; if (t > a) a = t; if (a >= b) break; } }
    return mejor;
}
static int busca(u64 yo, u64 el, int p, int a, int b, int paso) {
    u64 m = legales(yo, el), v; nodos++;
    if (!m) { if (paso) { int d = N(yo) - N(el); return d > 0 ? 20000 + d : d < 0 ? -20000 + d : 0; } return -busca(el, yo, p, -b, -a, 1); }
    if (p <= 0) return valor(yo, el);
    int l[34], nota[34], n = 0, i, j, mejor = -99999;
    for (v = m; v; v &= v - 1) { int c = __builtin_ctzll(v), t = 0; if (p > 1) { u64 f = come(yo, el, c); t = p > 3 ? busca(el & ~f, yo | f | 1ull << c, p > 6 ? 2 : 0, -99999, 99999, 0) : N(legales(el & ~f, yo | f | 1ull << c)) * 8 - ((ESQ >> c & 1) ? 90 : 0) + ((EQUIS >> c & 1) ? 40 : 0); }
        for (i = n++; i > 0 && nota[i - 1] > t; i--) { nota[i] = nota[i - 1]; l[i] = l[i - 1]; } nota[i] = t; l[i] = c; }
    for (j = 0; j < n; j++) { u64 f = come(yo, el, l[j]); int t = -busca(el & ~f, yo | f | 1ull << l[j], p - 1, -b, -a, 0); if (t > mejor) { mejor = t; if (t > a) a = t; if (a >= b) break; } }
    return mejor;
}
/* la mejor jugada; con `exactas` vacias o menos, el resultado exacto. En *val, su valor; en vals, el de cada casilla en los finales */
EXP int elige(u64 yo, u64 el, int prof, int exactas, int *val, int *vals) {
    u64 m = legales(yo, el), v; int fin = 64 - N(yo | el) <= exactas, mejor = -99999, c0 = -1; nodos = 0;
    for (v = m; v; v &= v - 1) { int c = __builtin_ctzll(v); u64 f = come(yo, el, c); u64 y = yo | f | 1ull << c, e = el & ~f;
        int t = fin ? -final(e, y, vals ? -65 : -65, vals ? 65 : -mejor > 65 ? 65 : -mejor, 0) : -busca(e, y, prof - 1, -99999, -mejor, 0);
        if (vals) vals[c] = t; if (t > mejor) { mejor = t; c0 = c; } }
    *val = mejor; return c0;
}
/* una posicion con `vac` vacias en la que el que mueve (en t[0]) puede acabar la partida ganando con una jugada, y tiene mas de una */
static unsigned sem; static unsigned dado(void) { sem = sem * 1103515245u + 12345u; return sem >> 16 & 0x7FFF; }
EXP int golpe(unsigned s, int vac, u64 *t) {
    sem = s; for (int v = 0; v < 20000000; v++) { u64 a = 0x0000000810000000ull, b = 0x0000001008000000ull, m; int p = 0;
        while (64 - N(a | b) > vac) { m = legales(a, b); if (!m) { u64 x = a; a = b; b = x; if (++p == 2) break; continue; } p = 0;
            int k = dado() % N(m); while (k--) m &= m - 1; int c = __builtin_ctzll(m); u64 f = come(a, b, c); u64 y = a | f | 1ull << c; a = b & ~f; b = y; }
        if (p == 2) continue; m = legales(a, b); if (N(m) < 2) continue;
        for (u64 w = m; w; w &= w - 1) { int c = __builtin_ctzll(w); u64 f = come(a, b, c), y = a | f | 1ull << c, e = b & ~f; if (N(y) > N(e) && !legales(y, e) && !legales(e, y)) { t[0] = a; t[1] = b; return c; } } }
    return -1;
}
EXP u64 mirados(void) { return nodos; }
