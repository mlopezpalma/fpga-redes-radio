"""Gráficas pequeñas del capítulo 10: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal.
Los números salen de las redes de hdl/10a-ordenacion/redes.py (contadas) y del
barrido del banco (evidencia/10a-barrido.json), a través de calculos/cap10.py.
Salida: png/10-g-<nombre>.png.   Uso: python figuras/10_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap10 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
MARCA = {"transposicion": "^", "bitonica": "s", "par_impar": "o"}
ETQ = {"transposicion": "transposición", "bitonica": "bitónica", "par_impar": "par-impar"}
NS = [2 ** k for k in range(1, 11)]


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"10-g-{nombre}.png", dpi=300)
    plt.close(fig)


def eje_n(a):
    a.set_xscale("log", base=2)
    a.set_xticks([2, 8, 32, 128, 512])
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
    a.set_xlabel("N (números)")


@grafica
def bitonica():
    fig, (a, b) = panel(2)
    cont = [C.contar("bitonica", n)[0] for n in NS]
    nn = np.logspace(1, 10, 100, base=2)
    a.plot(nn, [C.c_bitonica(n) for n in nn], color=G1, label="(N/4)·L·(L+1)")
    a.plot(NS, cont, "s", ms=3, mfc="white", color="k", label="contados en la red")
    a.set_yscale("log")
    eje_n(a)
    a.set_ylabel("comparadores")
    a.legend(loc="upper left")
    L = np.arange(1, 11)
    b.plot(L, [C.c_bitonica(2.0 ** l) / 2 ** l for l in L], "k.-", ms=4)
    b.set_xlabel("L = log₂ N")
    b.set_ylabel("comparadores por cable")
    guardar(fig, "bitonica")


@grafica
def profundidad():
    fig, (a, b) = panel(2)
    nn = np.logspace(1, 10, 100, base=2)
    a.plot(nn, [C.profundidad(n) for n in nn], color=G1, label="L·(L+1)/2")
    for red in ("bitonica", "par_impar"):
        a.plot(NS, [C.contar(red, n)[1] for n in NS], MARCA[red], ms=3, mfc="white",
               color="k", label=ETQ[red])
    a.plot(NS[:7], [C.contar("transposicion", n)[1] for n in NS[:7]], "^", ms=3,
           color=G1, label="transposición")
    a.set_yscale("log")
    eje_n(a)
    a.set_ylabel("capas (ciclos de latencia)")
    a.legend(loc="lower right", fontsize=7)
    L = np.arange(1, 11)
    b.bar(L, L, color="0.6", label="última mezcla: L capas")
    b.bar(L, L * (L - 1) / 2, bottom=L, color="0.85", ec="k", lw=0.3,
          label="D(N/2) anteriores")
    b.set_xlabel("L = log₂ N")
    b.set_ylabel("D(N)")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "profundidad")


@grafica
def par_impar():
    fig, (a, b) = panel(2)
    cont = [C.contar("par_impar", n)[0] for n in NS]
    nn = np.logspace(1, 10, 100, base=2)
    a.plot(nn, [C.c_par_impar(n) for n in nn], color=G1, label="fórmula")
    a.plot(NS, cont, "o", ms=3, mfc="white", color="k", label="contados")
    a.set_yscale("log")
    eje_n(a)
    a.set_ylabel("comparadores")
    a.legend(loc="upper left")
    r = [C.contar("par_impar", n)[0] / C.contar("bitonica", n)[0] for n in NS]
    b.plot(NS, r, "ko-", ms=3, mfc="white")
    b.axhline(1, color=G2, lw=0.6, ls="--")
    b.text(4, 1.01, "límite: 1", fontsize=7, color=G1)
    eje_n(b)
    b.set_ylim(0.6, 1.05)
    b.set_ylabel("par-impar / bitónica")
    guardar(fig, "par-impar")


@grafica
def cota():
    fig, (a, b) = panel(2)
    nn = np.array(NS)
    a.plot(nn, [C.cota(n) for n in nn], "k-", label="⌈log₂ N!⌉ (cota)")
    a.plot(nn, [C.c_par_impar(n) for n in nn], "o", ms=3, mfc="white", color="k",
           label="par-impar")
    a.plot(nn, nn * np.log2(nn), ":", color=G1, label="N·log₂ N")
    a.set_yscale("log")
    eje_n(a)
    a.set_ylabel("comparadores")
    a.legend(loc="upper left", fontsize=7)
    b.plot(nn, [C.c_par_impar(n) / C.cota(n) for n in nn], "ko-", ms=3, mfc="white")
    eje_n(b)
    b.set_ylabel("par-impar / cota")
    b.axhline(1, color=G2, lw=0.6, ls="--")
    guardar(fig, "cota")


@grafica
def cero_uno():
    fig, (a, b) = panel(2)
    n = np.arange(2, 33)
    a.plot(n, n * np.log10(2), "k-", label="2ᴺ binarias")
    a.plot(n, [math.lgamma(k + 1) / math.log(10) for k in n], "--", color=G1,
           label="N! permutaciones")
    a.plot(n, 8 * n * np.log10(2), ":", color="k", label="2ᴺᵂ, W = 8")
    a.axhline(math.log10(1e8 * 3.156e7), color=G2, lw=0.6, label="1 año a 10⁸ vectores/s")
    a.set_xlabel("N")
    a.set_ylabel("log₁₀ (vectores de prueba)")
    a.set_ylim(top=135)
    a.legend(loc="upper left", fontsize=7)
    # f monótona conmuta con el comparador; una que no lo es, no
    rng = np.random.default_rng(10)
    x, y = rng.uniform(-1.2, 1.2, 300), rng.uniform(-1.2, 1.2, 300)
    for f, mk, col, et in ((lambda v: v ** 3, "o", "k", "f(v) = v³ (monótona)"),
                           (np.sin, "x", G1, "f(v) = sen 2v (no)")):
        g = (lambda v: np.sin(2 * v)) if f is np.sin else f
        b.plot(g(np.minimum(x, y)), np.minimum(g(x), g(y)), mk, ms=1.8, color=col,
               mfc="none", mew=0.4, label=et)
    b.set_xlabel("f(min(a, b))")
    b.set_ylabel("min(f(a), f(b))")
    b.legend(loc="lower right", fontsize=7, markerscale=2)
    guardar(fig, "cero-uno")


def _barrido(rec):
    b = C.barrido()
    out = {}
    for red in C.REDES:
        pts = [(n, b[f"{red}-N{n}"]["ecp5"]["recursos"][rec]) for n in (4, 8, 16, 32)
               if b.get(f"{red}-N{n}", {}).get("ecp5")]
        out[red] = pts
    return out


@grafica
def biestables():
    fig, (a, b) = panel(2)
    m = _barrido("ff")
    for red, pts in m.items():
        n = np.array([p[0] for p in pts])
        teo = [C.contar(red, k)[1] * (k * 8 + 1) for k in n]
        a.plot(n, teo, "-", color=G2, lw=0.8)
        a.plot(n, [p[1] for p in pts], MARCA[red], ms=3.5, mfc="white", color="k",
               label=ETQ[red])
        b.plot(teo, [p[1] for p in pts], MARCA[red], ms=3.5, mfc="white", color="k")
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xticks([4, 8, 16, 32])
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
    a.set_xlabel("N (W = 8)")
    a.set_ylabel("biestables (ECP5)")
    a.legend(loc="upper left", fontsize=7)
    lim = [100, 1e4]
    b.plot(lim, lim, color=G2, lw=0.6)
    b.set_xscale("log")
    b.set_yscale("log")
    b.set_xlabel("D·(N·W + 1)")
    b.set_ylabel("medidos por yosys")
    guardar(fig, "biestables")


@grafica
def luts():
    fig, (a, b) = panel(2)
    lu, ac = _barrido("lut"), _barrido("acarreo")
    for red in C.REDES:
        n = np.array([p[0] for p in lu[red]])
        c = [C.contar(red, k)[0] for k in n]
        a.plot(c, [p[1] for p in lu[red]], MARCA[red], ms=3.5, mfc="white", color="k",
               label=ETQ[red])
        b.plot(c, [p[1] for p in ac[red]], MARCA[red], ms=3.5, mfc="white", color="k")
    cc = np.array([3, 600])
    a.plot(cc, 16 * cc, color=G2, lw=0.6, label="2W·C")
    b.plot(cc, 4 * cc, color=G2, lw=0.6, label="(W/2)·C")
    for x in (a, b):
        x.set_xscale("log")
        x.set_yscale("log")
        x.set_xlabel("comparadores C")
    a.set_ylabel("LUT4 (ECP5)")
    b.set_ylabel("celdas CCU2C (ECP5)")
    a.legend(loc="upper left", fontsize=7)
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "luts")


@grafica
def lineas():
    fig, (a, b) = panel(2)
    bb = C.barrido()
    aj = C.ajuste_lineas()
    for red in C.REDES:
        pts = [(n, bb[f"{red}-N{n}"]["lineas_amaranth"]) for n in (4, 8, 16, 32)
               if "lineas_amaranth" in bb.get(f"{red}-N{n}", {})]
        a.plot([p[0] for p in pts], [p[1] for p in pts], MARCA[red], ms=3.5,
               mfc="white", color="k", label=ETQ[red])
        if aj:
            (al, be, ga), _ = aj
            pred = [al * C.contar(red, n)[0] + be * n * C.contar(red, n)[1] + ga
                    for n, _ in pts]
            b.plot(pred, [p[1] for p in pts], MARCA[red], ms=3.5, mfc="white",
                   color="k")
    fuente = sum(C.lineas(f) for f in C.FUENTES["amaranth"][0])
    a.axhline(fuente, color=G1, ls="--", lw=0.7)
    a.text(4, fuente * 1.3, "generador (fijo)", fontsize=7, color=G1)
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xticks([4, 8, 16, 32])
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
    a.set_xlabel("N (W = 8)")
    a.set_ylabel("líneas de Verilog generado")
    a.legend(loc="upper left", fontsize=7)
    lim = [100, 2e4]
    b.plot(lim, lim, color=G2, lw=0.6)
    b.set_xscale("log")
    b.set_yscale("log")
    b.set_xlabel("ajuste α·C + β·N·D + γ")
    b.set_ylabel("medidas")
    guardar(fig, "lineas")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
