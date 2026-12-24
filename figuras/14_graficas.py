"""Gráficas pequeñas del capítulo 14: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del
modelo de hdl/14a-avalon-mm a través de calculos/cap14.py.
Salida: png/14-g-<nombre>.png.   Uso: python figuras/14_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap14 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"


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
    fig.savefig(PNG / f"14-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def caudal():
    w = np.arange(0, 9)
    fig, (a, b) = panel()
    for f, est, m in [(100, "-", "s"), (50, "--", "o")]:
        a.plot(w, C.caudal(f, 32, w), est, color="k" if f == 100 else G1, marker=m, ms=2.5,
               label=f"{f} MHz, 32 bits")
    a.set_xlabel("ciclos de espera w por transferencia")
    a.set_ylabel("caudal (MB/s)")
    a.legend()
    b.plot(w, 1 / (1 + w), "k-o", ms=2.5)
    b.axhline(0.5, color=G2, lw=0.6)
    b.annotate("w = 1: la mitad", (1, 0.5), xytext=(3, 0.7), arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.set_xlabel("w")
    b.set_ylabel("aprovechamiento 1/(1 + w)")
    b.set_ylim(0, 1.05)
    guardar(fig, "caudal")


@grafica
def segmentada():
    n = np.arange(1, 33)
    fig, (a, b) = panel()
    for L, col in [(1, "k"), (3, G1)]:
        a.plot(n, C.ciclos_lecturas(n, L), "-", color=col, label=f"segmentada, L = {L}")
        a.plot(n, C.ciclos_lecturas(n, L, False), ":", color=col, label=f"una a una, L = {L}")
        b.plot(n, n / C.ciclos_lecturas(n, L), "-", color=col, label=f"L = {L}")
    a.set_xlabel("lecturas n")
    a.set_ylabel("ciclos")
    a.legend(fontsize=7)
    b.axhline(1, color=G2, lw=0.6)
    b.set_xlabel("lecturas n")
    b.set_ylabel("n / (n + L)")
    b.set_ylim(0, 1.05)
    b.legend(loc="lower right")
    guardar(fig, "segmentada")


@grafica
def division():
    q, r, tray = C.DIV.divide(100, 7, 8)
    i = np.arange(len(tray))
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.6, 1]})
    a.step(i, tray, where="post", color="k", label="resto parcial r")
    a.plot(i, tray, "o", ms=2.5, color="k")
    a.axhline(7, color=G1, ls="--", lw=0.7, label="divisor d = 7")
    a.set_xlabel("iteración")
    a.set_ylabel("r")
    a.set_ylim(-0.5, 10.5)
    a.legend(loc="upper left", ncol=2)
    bits = [(q >> (7 - k)) & 1 for k in range(8)]
    b.bar(range(1, 9), bits, color=G1, width=0.6)
    for k, v in enumerate(bits):
        b.text(k + 1, v + 0.05, str(v), ha="center", va="bottom")
    b.set_xlabel("iteración (bit de cociente)")
    b.set_ylabel("$q_i$")
    b.set_ylim(0, 1.4)
    b.set_yticks([0, 1])
    b.set_xticks(range(1, 9))
    b.set_title(f"100 = {q}·7 + {r}", fontsize=7)
    guardar(fig, "division")


@grafica
def espera():
    k = np.arange(1, 41)
    fig, (a, b) = panel()
    for W, col in [(32, "k"), (16, G1)]:
        a.plot(k, [C.espera(x, W) for x in k], "-", color=col, label=f"W = {W}")
    # medida en el modelo ciclo a ciclo de 14a: escribir el divisor, esperar k − 1 ciclos, leer
    med = []
    for x in range(1, 41, 3):
        m = C.DIV.Divisor(32)
        m.flanco(3, 0, 1, 7)
        for _ in range(x - 1):
            m.flanco()
        n = 0
        while m.flanco(4, 1, 0):
            n += 1
        med.append((x, n))
    a.plot(*zip(*med), "o", ms=2.5, mfc="white", color="k", label="modelo, W = 32")
    a.set_xlabel("k (ciclos desde que se lanza)")
    a.set_ylabel("ciclos de waitrequest")
    a.legend()
    tot = [x + C.espera(x) for x in k]
    b.plot(k, tot, "k-")
    b.axhline(33, color=G2, lw=0.6)
    b.text(1, 37.5, "W + 1 = 33: antes no hay dato", fontsize=7)
    b.set_xlabel("k")
    b.set_ylabel("k + w(k): cuándo se acepta")
    b.set_ylim(0, 45)
    guardar(fig, "espera")


@grafica
def puente():
    t = np.linspace(0, 400, 200)
    fig, (a, b) = panel()
    for W, est in [(32, "-"), (16, "--"), (8, ":")]:
        a.plot(t, 3 * t + 1000 * W / 50, est, color="k", label=f"W = {W}")
    a.set_xlabel("$t_{acc}$ por acceso (ns)")
    a.set_ylabel("t por división (ns)")
    a.legend()
    f = np.array([25, 50, 100, 150])
    b.plot(f, 1000 * 32 / f, "k-o", ms=2.5, label="W/f, W = 32")
    b.plot(f, 1000 * 16 / f, "-o", color=G1, ms=2.5, label="W/f, W = 16")
    b.set_xlabel("f de la FPGA (MHz)")
    b.set_ylabel("cálculo (ns)")
    b.legend()
    guardar(fig, "puente")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
