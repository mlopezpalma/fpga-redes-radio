"""Modelo de referencia de la FFT en flujo (bit a bit igual que rtl/fft.v y rtl/fft.vhd).

FFT radix-2 con diezmado en frecuencia (DIF), en coma fija:
  - datos complejos de W bits con signo; factores de giro de T bits, escala 2^(T-2) (el 1 es exacto);
  - en cada etapa, la mariposa suma y resta; si el bit s de ESCALA vale 1, divide entre 2 con redondeo
    al par más cercano; después satura a W bits;
  - la diferencia se multiplica por W_M^k (M = tamaño de la mariposa de la etapa), se redondea
    (+2^(T-3) y desplazamiento de T-2 bits) y se satura a W bits;
  - la salida sale en orden natural; con INVERSA = 1 se intercambian real e imaginaria a la entrada y a
    la salida, lo que da la transformada inversa (con todas las etapas escaladas, la IDFT exacta).
Uso: python modelo.py  → escribe rtl/w8.hex … rtl/w4096.hex (factores de giro de cada tamaño de mariposa).
"""
import numpy as np

NMAX = 4096          # tamaño máximo con tablas generadas


def latencia(N):
    """Ciclos de entrada válidos desde la muestra n de una trama hasta la salida del bin n."""
    return 2 * N + 3 * (N.bit_length() - 1) + 1


def giros(M, T=18):
    """W_M^k = exp(-j·2πk/M) para k < M/2, enteros con escala 2^(T-2): (re, im)."""
    k = np.arange(M // 2)
    S = 1 << (T - 2)
    return (np.round(S * np.cos(2 * np.pi * k / M)).astype(np.int64),
            np.round(-S * np.sin(2 * np.pi * k / M)).astype(np.int64))


def sat(v, W):
    lo, hi = -(1 << (W - 1)), (1 << (W - 1)) - 1
    return np.minimum(np.maximum(v, lo), hi)


def mitad(v):
    """v/2 redondeado al par más cercano: suelo(v/2) + (bit0 AND bit1)."""
    return (v >> 1) + ((v & 1) & ((v >> 1) & 1))


def escala_bit(escala, s):
    return escala < 0 or (escala >> s) & 1


def fft(xr, xi, N=256, W=16, T=18, escala=-1, inversa=False, etapas=None):
    """FFT de una trama de N muestras enteras. Devuelve (Xr, Xi) en orden natural.
    etapas: si es una lista, guarda en ella (re, im) tras cada etapa, en el orden de la memoria."""
    S = N.bit_length() - 1
    assert 1 << S == N and len(xr) == N
    r = np.array(xr, dtype=np.int64)
    i = np.array(xi, dtype=np.int64)
    if inversa:
        r, i = i, r
    for s in range(S):
        D = N >> (s + 1)
        wr, wi = giros(2 * D, T)
        r = r.reshape(-1, 2, D)
        i = i.reshape(-1, 2, D)
        ar, ai, br, bi = r[:, 0], i[:, 0], r[:, 1], i[:, 1]
        sr, si, dr, di = ar + br, ai + bi, ar - br, ai - bi
        if escala_bit(escala, s):
            sr, si, dr, di = mitad(sr), mitad(si), mitad(dr), mitad(di)
        sr, si, dr, di = sat(sr, W), sat(si, W), sat(dr, W), sat(di, W)
        pr = dr * wr - di * wi
        pi = dr * wi + di * wr
        uno = 1 << (T - 3)
        dr = sat((pr + uno) >> (T - 2), W)
        di = sat((pi + uno) >> (T - 2), W)
        r = np.stack([sr, dr], axis=1).reshape(N)
        i = np.stack([si, di], axis=1).reshape(N)
        if etapas is not None:
            etapas.append((r.copy(), i.copy()))
    rev = np.array([int(f"{k:0{S}b}"[::-1], 2) for k in range(N)])
    r, i = r[rev], i[rev]
    if inversa:
        r, i = i, r
    return r, i


def flujo(tramas, **kw):
    """FFT de varias tramas seguidas: lista de (xr, xi) → lista de (Xr, Xi)."""
    return [fft(xr, xi, **kw) for xr, xi in tramas]


if __name__ == "__main__":
    from pathlib import Path
    rtl = Path(__file__).parent / "rtl"
    M = 8
    while M <= NMAX:
        wr, wi = giros(M)
        # una palabra de 36 bits por k: {re[17:0], im[17:0]}
        txt = "".join(f"{((int(a) & 0x3FFFF) << 18) | (int(b) & 0x3FFFF):09x}\n" for a, b in zip(wr, wi))
        (rtl / f"w{M}.hex").write_text(txt)
        M *= 2
