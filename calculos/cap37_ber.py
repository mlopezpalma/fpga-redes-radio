"""Simulaciones de BER del capítulo 37 (Codificación de canal) → evidencia/37-ber.json.

Tarda unos minutos; calculos/cap37.py solo lee el resultado. Todo usa los modelos de hdl/37a-hamming y
hdl/37b-viterbi: el Viterbi va vectorizado sobre muchas tramas a la vez, y antes de simular se comprueba que da
exactamente los mismos bits que modelo.viterbi() (el que compara el banco con el HDL) en tramas con ruido.

Uso: python calculos/cap37_ber.py
"""
import importlib.util
import json
import math
import sys
import time
from pathlib import Path

import numpy as np
from scipy.special import erfc

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


HAM = _modelo("37a-hamming")
VIT = _modelo("37b-viterbi")


def qfun(x):
    return 0.5 * erfc(np.asarray(x) / math.sqrt(2))


# ---------------------------------------------------------------- enrejado
def enrejado(k=VIT.K, g0=VIT.G0, g1=VIT.G1):
    """Para cada estado j: predecesores p0, p1 y pareja esperada (2·c0 + c1) desde cada uno."""
    S = 1 << (k - 1)
    p0 = np.array([(j << 1) & (S - 1) for j in range(S)])
    l0, l1 = [], []
    for j in range(S):
        u = j >> (k - 2)
        a, b = VIT.salidas(u, p0[j], k, g0, g1), VIT.salidas(u, p0[j] | 1, k, g0, g1)
        l0.append(2 * a[0] + a[1])
        l1.append(2 * b[0] + b[1])
    return p0, p0 | 1, np.array(l0), np.array(l1)


def ramas(r0, r1, lmax):
    """(F, 4) métricas de rama de las cuatro parejas esperadas."""
    return np.stack([r0 + r1, r0 + lmax - r1, lmax - r0 + r1, 2 * lmax - r0 - r1], axis=1)


def viterbi_lote(r0, r1, k=VIT.K, g0=VIT.G0, g1=VIT.G1, q=VIT.Q):
    """Viterbi de trama terminada sobre F tramas a la vez (r0, r1: enteros (F, T)). Métricas enteras sin
    módulo: da las mismas decisiones que el hardware mientras |a − b| < 2^(W−1); devuelve también ese máximo."""
    F, T = r0.shape
    S, lmax = 1 << (k - 1), (1 << q) - 1
    p0, p1, l0, l1 = enrejado(k, g0, g1)
    m = np.full((F, S), (k - 1) * 2 * lmax + 1, dtype=np.int64)
    m[:, 0] = 0
    dec = np.zeros((T, F, S), dtype=np.uint8)
    dif_max = 0
    for t in range(T):
        bm = ramas(r0[:, t].astype(np.int64), r1[:, t].astype(np.int64), lmax)
        a = m[:, p0] + bm[:, l0]
        b = m[:, p1] + bm[:, l1]
        dif_max = max(dif_max, int(np.abs(a - b).max()))
        elige = a > b
        dec[t] = elige
        m = np.where(elige, b, a)
        m -= m.min(axis=1, keepdims=True)          # no cambia ninguna decisión
    s = np.zeros(F, dtype=np.int64)
    bits = np.zeros((F, T), dtype=np.uint8)
    filas = np.arange(F)
    for t in range(T - 1, -1, -1):
        bits[:, t] = s >> (k - 2)
        s = ((s << 1) & (S - 1)) | dec[t, filas, s]
    return bits[:, :T - (k - 1)], dif_max


def codifica_lote(info, k=VIT.K, g0=VIT.G0, g1=VIT.G1):
    """info (F, N) → bits codificados c0, c1 (F, N + K − 1) con las colas a cero."""
    F, N = info.shape
    u = np.concatenate([info, np.zeros((F, k - 1), dtype=np.uint8)], axis=1).astype(np.int64)
    pad = np.concatenate([np.zeros((F, k - 1), dtype=np.int64), u], axis=1)
    c = []
    for g in (g0, g1):
        acc = np.zeros_like(u)
        for i in range(k):                       # bit k−1−i del generador multiplica a u[n − i]
            if (g >> (k - 1 - i)) & 1:
                acc ^= pad[:, k - 1 - i: k - 1 - i + u.shape[1]]
        c.append(acc.astype(np.uint8))
    return c[0], c[1]


def cuantifica_lote(y, q=VIT.Q, paso=0.5):
    if q == 1:
        return (y < 0).astype(np.int64)
    return np.clip(np.floor(-y / paso).astype(np.int64) + (1 << (q - 1)), 0, (1 << q) - 1)


def canal(c, ebn0_db, rate, rng):
    sigma = math.sqrt(1 / (2 * rate * 10 ** (ebn0_db / 10)))
    return 1.0 - 2.0 * c + rng.normal(0, sigma, c.shape)


def comprueba_modelo(rng, tramas=30):
    """El Viterbi vectorizado da los mismos bits que modelo.viterbi() con ruido (blando y duro)."""
    for q in (3, 1):
        info = rng.integers(0, 2, (tramas, 60), dtype=np.uint8)
        c0, c1 = codifica_lote(info)
        assert all(list(zip(c0[f], c1[f])) == VIT.codifica(list(info[f]) + [0] * (VIT.K - 1))
                   for f in range(tramas))
        r0 = cuantifica_lote(canal(c0, 2.0, 0.5, rng), q)
        r1 = cuantifica_lote(canal(c1, 2.0, 0.5, rng), q)
        bits, _ = viterbi_lote(r0, r1, q=q)
        for f in range(tramas):
            ref = dict(VIT.viterbi(list(r0[f]), list(r1[f]), q=q))
            assert [ref[i] for i in range(60)] == list(bits[f]), "el modelo vectorizado no coincide"
    return True


def ber_viterbi(ebn0_db, q, rng, n_info=200, lote=3000, errores_min=300, bits_max=4_000_000):
    err = tot = dmax = 0
    while err < errores_min and tot < bits_max:
        info = rng.integers(0, 2, (lote, n_info), dtype=np.uint8)
        c0, c1 = codifica_lote(info)
        r0 = cuantifica_lote(canal(c0, ebn0_db, 0.5, rng), q)
        r1 = cuantifica_lote(canal(c1, ebn0_db, 0.5, rng), q)
        bits, d = viterbi_lote(r0, r1, q=q)
        err += int((bits != info).sum())
        tot += info.size
        dmax = max(dmax, d)
    return err, tot, dmax


def ber_rastreo(ebn0_db, profundidades, rng, F=2000, T=1600, arranque=100):
    """Decodificador de ventana deslizante (intercambio de registros de 64 bits): el bit de hace D pasos se
    lee en el superviviente del mejor estado. Devuelve la BER para cada profundidad D."""
    k, q = VIT.K, VIT.Q
    S, lmax = 1 << (k - 1), (1 << q) - 1
    p0, p1, l0, l1 = enrejado()
    info = rng.integers(0, 2, (F, T), dtype=np.uint8)
    c0, c1 = codifica_lote(info)
    r0 = cuantifica_lote(canal(c0[:, :T], ebn0_db, 0.5, rng), q)
    r1 = cuantifica_lote(canal(c1[:, :T], ebn0_db, 0.5, rng), q)
    m = np.zeros((F, S), dtype=np.int64)
    surv = np.zeros((F, S), dtype=np.uint64)
    u = (np.arange(S) >> (k - 2)).astype(np.uint64)
    err = {D: 0 for D in profundidades}
    tot = {D: 0 for D in profundidades}
    filas = np.arange(F)
    for t in range(T):
        bm = ramas(r0[:, t], r1[:, t], lmax)
        a = m[:, p0] + bm[:, l0]
        b = m[:, p1] + bm[:, l1]
        elige = a > b
        m = np.where(elige, b, a)
        m -= m.min(axis=1, keepdims=True)
        prev = np.where(elige, surv[:, p1], surv[:, p0])
        surv = (prev << np.uint64(1)) | u
        mejor = np.argmin(m, axis=1)
        sm = surv[filas, mejor]
        for D in profundidades:
            if t - D + 1 >= arranque:
                bit = ((sm >> np.uint64(D - 1)) & np.uint64(1)).astype(np.uint8)
                err[D] += int((bit != info[:, t - D + 1]).sum())
                tot[D] += F
    return {D: err[D] / tot[D] for D in profundidades}


def ber_hamming(ebn0_db, rng, palabras=200_000, errores_min=300, bits_max=40_000_000):
    """SECDED (72, 64) con decisión dura: la BER de los datos tras decodificar (modelo de 37a vectorizado)."""
    K = 64
    R = HAM.bits_paridad(K)
    N = K + R + 1
    rate = K / N
    p = float(qfun(math.sqrt(2 * rate * 10 ** (ebn0_db / 10))))
    H = np.array([[(pos >> j) & 1 for pos in range(N)] for j in range(R)], dtype=np.int64)
    dpos = np.array(HAM.posiciones(K))
    err = tot = 0
    while err < errores_min and tot < bits_max:
        e = (rng.random((palabras, N)) < p).astype(np.int64)     # código lineal: basta el patrón de error
        s = ((e @ H.T) % 2) @ (1 << np.arange(R))
        pg = e.sum(axis=1) % 2
        uno = (pg == 1) & (s < N)
        e[np.where(uno)[0], s[uno]] ^= 1
        err += int(e[:, dpos].sum())
        tot += palabras * K
    return err, tot, p


def main():
    rng = np.random.default_rng(32)
    t0 = time.time()
    r = {"comprobado_con_modelo": comprueba_modelo(rng)}
    puntos = [round(x, 2) for x in np.arange(0, 8.01, 0.5)]
    r["viterbi"] = {}
    for q in (3, 1):
        filas = []
        for e in puntos:
            err, tot, d = ber_viterbi(e, q, rng)
            filas.append({"ebn0_db": e, "errores": err, "bits": tot, "ber": err / tot, "dif_max": d})
            print(f"Viterbi Q={q} {e} dB: {err}/{tot}", file=sys.stderr)
            if err == 0:
                break
        r["viterbi"][f"q{q}"] = filas
    r["hamming"] = []
    for e in puntos + [8.5, 9.0, 9.5, 10.0]:
        err, tot, p = ber_hamming(e, rng)
        r["hamming"].append({"ebn0_db": e, "errores": err, "bits": tot, "ber": err / tot, "p_canal": p})
        print(f"Hamming {e} dB: {err}/{tot}", file=sys.stderr)
        if err == 0:
            break
    prof = [6, 8, 10, 12, 16, 20, 24, 30, 36, 42, 48, 56, 63]
    r["rastreo"] = {}
    for e in (2.0, 3.0, 4.0):
        b = ber_rastreo(e, prof, rng)
        r["rastreo"][str(e)] = {str(D): v for D, v in b.items()}
        print(f"rastreo {e} dB: {b}", file=sys.stderr)
    r["segundos"] = round(time.time() - t0, 1)
    (REPO / "evidencia" / "37-ber.json").write_text(json.dumps(r, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
