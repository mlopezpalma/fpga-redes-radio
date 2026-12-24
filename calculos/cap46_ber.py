"""Simulaciones de BER del capítulo 46 (Modulaciones digitales) → evidencia/46-ber.json.

QPSK y 16-QAM pasan por los modelos bit a bit de los diseños: modulador (hdl/46a-mod-qpsk o la solución
46-e9-mod-qam16), canal con ruido gaussiano redondeado a 16 bits, filtro adaptado de hdl/46b-demod-qpsk y
decisor (signo, o la solución 46-e10-decisor-qam16). BPSK y FSK coherente se simulan símbolo a símbolo en el
espacio de señales (coma flotante), porque no tienen diseño. Tarda un par de minutos; calculos/cap46.py lee el
resultado.

Uso: python calculos/cap46_ber.py
"""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _modelo("hdl/46a-mod-qpsk", "modelo_46a")
DEM = _modelo("hdl/46b-demod-qpsk", "modelo_46b")
QAM = _modelo("soluciones/46-e9-mod-qam16", "modelo_41e9")
DEC = _modelo("soluciones/46-e10-decisor-qam16", "modelo_41e10")
EBN0 = list(range(0, 11))
OBJETIVO = 300          # errores de bit por punto (o el máximo de símbolos)
MAX_SIM = 20_000_000


def bits_distintos(a, b, nbits):
    x = np.asarray(a, dtype=np.int64) ^ np.asarray(b, dtype=np.int64)
    return int(sum(np.sum((x >> k) & 1) for k in range(nbits)))


def qpsk(eb, rng, n):
    s = rng.integers(0, 4, n)
    i, q = MOD.modula(s)
    ri, rq = DEM.canal(i, q, eb, rng)
    _, _, d = DEM.demod(ri, rq)
    r = DEM.RETARDO
    return bits_distintos(s[:-r], d[r:], 2), 2 * (n - r)


def qam16(eb, rng, n):
    s = rng.integers(0, 16, n)
    i, q = QAM.modula(s)
    ri, rq = DEM.canal(i, q, eb - 10 * np.log10(2.5), rng)   # canal() mide Eb con |a|² = 2 y 2 bits
    zi, zq, _ = DEM.demod(ri, rq)
    d = DEC.decide(zi, zq, 2 * DEM.Z1)
    r = DEM.RETARDO
    return bits_distintos(s[:-r], d[r:], 4), 4 * (n - r)


def bpsk(eb, rng, n):
    b = rng.integers(0, 2, n)
    r = (1 - 2 * b) + np.sqrt(1 / (2 * 10 ** (eb / 10))) * rng.standard_normal(n)   # Eb = 1, σ² = N0/2
    return int(np.sum((r < 0) != b)), n


def fsk(eb, rng, n):
    """FSK binaria coherente: dos tonos ortogonales, s = √Eb·φ_b; decide el correlador mayor."""
    b = rng.integers(0, 2, n)
    s = np.sqrt(1 / (2 * 10 ** (eb / 10)))
    r0 = (b == 0) + s * rng.standard_normal(n)
    r1 = (b == 1) + s * rng.standard_normal(n)
    return int(np.sum((r1 > r0) != b)), n


def curva(f, semilla, simbolos_por_lote, ebs=EBN0):
    rng = np.random.default_rng(semilla)
    out = []
    for eb in ebs:
        err = tot = 0
        while err < OBJETIVO and tot < MAX_SIM * 2:
            e, t = f(eb, rng, simbolos_por_lote)
            err, tot = err + e, tot + t
        out.append({"ebn0": eb, "errores": err, "bits": tot, "ber": err / tot})
        print(f.__name__, eb, err, tot, file=sys.stderr)
    return out


def main():
    r = {"qpsk": curva(qpsk, 41, 200_000), "qam16": curva(qam16, 42, 100_000, list(range(0, 15))),
         "bpsk": curva(bpsk, 43, 1_000_000), "fsk": curva(fsk, 44, 1_000_000, list(range(0, 14)))}
    (REPO / "evidencia" / "46-ber.json").write_text(json.dumps(r, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
