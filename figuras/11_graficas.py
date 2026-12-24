"""Gráficas pequeñas del capítulo 11: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los puntos son medidas de
Vitis HLS 2024.2 (evidencia/11-hls-*.json, vía calculos/cap11.py); las líneas, las fórmulas del capítulo.
Salida: png/11-g-<nombre>.png.   Uso: python figuras/11_graficas.py [nombre ...]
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

from calculos import cap11 as C  # noqa: E402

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
    fig.savefig(PNG / f"11-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def latencia():
    fig, (a, b) = panel()
    T = np.arange(1, 65)
    for ii, ls in ((1, "-"), (2, "--"), (4, ":")):
        a.plot(T, C.latencia_bucle(T, ii, 5), "k", ls=ls, label=f"II = {ii}")
    a.axhline(5, color=G2, lw=0.6)
    a.text(40, 12, "D = 5", color=G1)
    a.set_xlabel("iteraciones T")
    a.set_ylabel("ciclos")
    a.legend(loc="upper left")
    bs = C.bucles()
    x = np.array([C.latencia_bucle(T, ii, D) for _, T, ii, D, _ in bs])
    y = np.array([lat for *_, lat in bs])
    b.loglog(x, y, "ko", ms=3, mfc="white")
    lim = np.array([8, 1000])
    b.loglog(lim, lim, color=G1, lw=0.6)
    b.set_xlabel("(T − 1)·II + D")
    b.set_ylabel("latencia del informe")
    b.text(10, 300, f"{len(bs)} bucles medidos", color=G1)
    guardar(fig, "latencia")


@grafica
def aceleracion():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    T = np.logspace(0, 3, 200)
    D = 17
    for ii, ls in ((1, "-"), (2, "--"), (4, ":")):
        a.semilogx(T, C.aceleracion(T, ii, D), "k", ls=ls, label=f"II = {ii}")
        a.axhline(D / ii, color=G2, lw=0.6)
        a.text(1.3, D / ii + 0.4, f"D/II = {coma(round(D / ii, 2))}", color=G1)
    a.semilogx([64], [C.aceleracion(64, 1, D)], "ko", ms=3, mfc="white")
    a.set_xlabel("iteraciones T")
    a.set_ylabel("aceleración S")
    a.set_ylim(0, 19)
    a.legend(loc="center right")
    guardar(fig, "aceleracion")


@grafica
def recurrencia():
    fig, (a, b) = panel()
    fl = C.flotante()
    lam = np.array([x[2] for x in fl])
    a.plot([2, 12], [2, 12], color=G1, lw=0.7, label="II = λ/δ, δ = 1")
    a.plot(lam, [x[1] for x in fl], "ko", ms=3.5, mfc="white", label="II medido")
    for f, ii, l, ns in fl:
        a.annotate(f"{f} MHz", (l, ii), (l + 0.5, ii - 1.3), fontsize=7, color=G1)
    a.set_xlabel("latencia λ del sumador fadd (ciclos)")
    a.set_ylabel("II (ciclos)")
    a.legend(loc="upper left", fontsize=7)
    pk = C.parciales()
    K = np.array([k for k, *_ in pk])
    b.plot(K, [ii for _, ii, _ in pk], "ko", ms=3.5, mfc="white", label="II medido")
    kk = np.arange(1, 9)
    lam = C.flotante()[2][2]
    b.step(kk, np.ceil(lam / kk), where="mid", color=G1, lw=0.7, label=f"⌈{lam}/K⌉")
    b.set_xlabel("sumas parciales K (distancia δ)")
    b.set_ylabel("II (ciclos)")
    b.set_xticks([1, 2, 4, 8])
    b.legend(loc="upper right")
    guardar(fig, "recurrencia")


@grafica
def puertos():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    un = C.unroll()
    U = np.array([u for u, *_ in un])
    a.plot(U, [x[1] for x in un], "ko", ms=3.5, mfc="white", label="2 puertos (sin partir)")
    a.plot(U, [x[2] for x in un], "ks", ms=3, label="partición cíclica en U bancos")
    uu = np.arange(1, 9)
    a.step(uu, np.ceil(uu / 2), where="mid", color=G1, lw=0.7, label="⌈U/2⌉")
    a.set_xlabel("factor de desenrollado U")
    a.set_ylabel("II (ciclos)")
    a.set_xticks([1, 2, 4, 8])
    a.legend(loc="upper left")
    guardar(fig, "puertos")


@grafica
def compartir():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    co = C.compartir()
    ii = np.array([x[0] for x in co])
    a.semilogx(ii, [x[1]["dsp"] for x in co], "ko", ms=3.5, mfc="white", base=2, label="solo II")
    a.semilogx(ii, [x[2]["dsp"] for x in co], "ks", ms=3, base=2, label="II y ALLOCATION")
    i2 = np.logspace(0, 4, 50, base=2)
    a.semilogx(i2, 16 / i2, color=G1, lw=0.7, base=2, label="N/II")
    a.set_xticks([1, 2, 4, 8, 16])
    a.set_xticklabels(["1", "2", "4", "8", "16"])
    a.set_xlabel("intervalo de iniciación II")
    a.set_ylabel("DSP (estimación)")
    a.set_yticks([0, 4, 8, 12, 16])
    a.legend(loc="center right", bbox_to_anchor=(1, 0.62))
    guardar(fig, "compartir")


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n]()
