"""Gráficas pequeñas del capítulo 58: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap58.py y del modelo de hdl/58a-mac-doble.
Salida: png/58-g-<nombre>.png.   Uso: python figuras/58_graficas.py [nombre ...]
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap58 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
M = C.M


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if comas and a.get_xscale() == "linear" and not getattr(a, "sin_comas_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if comas and a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"58-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def pico():
    fig, (a, b) = panel()
    arqs = list(C.ARQ)
    x = np.arange(len(arqs))
    a.bar(x, [C.pico(q) / 1e9 for q in arqs], 0.6, color=G2, ec="k", lw=0.5)
    a.set_xticks(x, [q[1:] for q in arqs], rotation=45, fontsize=7)
    a.sin_comas_x = True
    a.set_xlabel("arquitectura B…")
    a.set_ylabel("pico a 300 MHz (10⁹ op/s)")
    dsp = [C.ARQ[q][3] for q in arqs]
    if all(dsp):
        macs = [C.ARQ[q][0] * C.ARQ[q][1] * C.ARQ[q][2] for q in arqs]
        b.plot(dsp, macs, "o", ms=3, mfc="none", mec="k")
        lim = max(dsp) * 1.1
        for m, est in ((1, "--"), (2, ":"), (4, "-.")):
            b.plot([0, lim], [0, m * lim], color=G1, ls=est, lw=0.6)
            b.text(lim * 0.98, m * lim * 0.98 if m < 4 else 2300, f"{m}", fontsize=7, color=G1,
                   ha="left", va="center")
        b.set_ylim(0, 2400)
        b.text(30, 2150, "rectas: 1, 2 y 4 MAC/DSP", fontsize=7, color=G1)
        b.set_xlabel("DSP48E2 de la DPU (PG338)")
        b.set_ylabel("MAC por ciclo")
    else:
        f = np.linspace(100, 400, 50)
        for q, est in (("B512", ":"), ("B1600", "--"), ("B4096", "-")):
            b.plot(f, C.pico(q, f * 1e6) / 1e9, color="k", ls=est, label=q)
        b.set_xlabel("frecuencia (MHz)")
        b.set_ylabel("10⁹ op/s")
        b.legend()
    guardar(fig, "pico")


@grafica
def ciclos():
    fig, (a, b) = panel()
    ci = np.arange(1, 81)
    a.step(ci, np.ceil(ci / 16), where="post", color="k", label="⌈C_i/16⌉".replace("_i", "ᵢ"))
    a.plot(ci, ci / 16, color=G1, ls="--", label="Cᵢ/16, ideal")
    a.set_xlabel("canales de entrada Cᵢ")
    a.set_ylabel("bloques de canales")
    a.legend(loc="upper left")
    wo = np.arange(1, 121)
    for pp, est in ((4, "--"), (8, "-")):
        b.plot(wo, wo / (np.ceil(wo / pp) * pp), color="k", ls=est, lw=0.7, label=f"PP = {pp}")
    for w in (7, 14, 28, 56, 112):
        b.plot(w, w / (math.ceil(w / 8) * 8), "o", ms=2.8, mfc="k", mec="k")
    b.set_xlabel("W₀ de salida (puntos: ResNet-50)")
    b.set_ylabel("aprovechamiento")
    b.set_ylim(0, 1.05)
    b.legend(loc="lower right")
    guardar(fig, "ciclos")


@grafica
def tiempo():
    red = C.resnet50()
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = np.arange(len(red))
    tc = np.array([C.ciclos_conv(c, "B4096") / C.F_DPU for c in red]) * 1e6
    tm = np.array([C.bytes_capa(c) / C.BETA for c in red]) * 1e6
    a.bar(x - 0.2, tc, 0.4, color="k", label="cómputo (ciclos/f)")
    a.bar(x + 0.2, tm, 0.4, color=G2, label="memoria (Q/β)")
    a.set_yscale("log")
    a.set_xlabel("capa de ResNet-50 (B4096, 300 MHz, 19,2 GB/s)")
    a.set_ylabel("tiempo (µs)")
    a.legend(loc="upper right", ncol=2)
    guardar(fig, "tiempo", comas=False)


@grafica
def pot2():
    fig, (a, b) = panel()
    r = np.logspace(-3, 0, 2000, base=2) * 1.0
    perd = [C.perdida_pot2(v) for v in r]
    a.plot(np.log2(r), perd, color="k")
    a.axhline(20 * math.log10(2), color=G1, ls="--", lw=0.6)
    a.set_xlabel("log₂ s (escala ideal)")
    a.set_ylabel("SQNR perdida (dB)")
    u = np.random.default_rng(52).uniform(0, 1, 200000)
    b.hist(20 * np.log10(2 ** u), bins=30, density=True, color=G2, ec="k", lw=0.3)
    b.axvline(float(np.mean(20 * np.log10(2 ** u))), color="k", ls="--", lw=0.7)
    b.set_xlabel("pérdida con log₂ s uniforme (dB)")
    b.set_ylabel("densidad")
    guardar(fig, "pot2")


@grafica
def empaquetado():
    fig, (a, b) = panel()
    rng = random.Random(52)
    s2s, err = [], []
    for _ in range(3000):
        n = rng.randrange(1, 8)
        tr = [(rng.randrange(-128, 128), rng.randrange(-128, 128), rng.randrange(-128, 128)) for _ in range(n)]
        P = sum(M.empaqueta(w1, w2) * x for x, w1, w2 in tr)
        s1, s2 = M.separa(P)
        s2s.append(s2)
        err.append(M.separa_ingenua(P)[0] - s1)
    a.plot(np.array(s2s) / 1000, err, "o", ms=1.2, mfc="k", mec="none")
    a.set_xlabel("S₂, parte baja (miles)")
    a.set_ylabel("error de sp ≫ 18")
    a.set_yticks([-1, 0])
    a.set_ylim(-1.5, 0.5)
    vals = list(range(-128, 128))
    w1, w2 = 77, -45
    alto = [(M.empaqueta(w1, w2) * x) >> 18 for x in vals]
    b.plot(vals, [h - w1 * x for h, x in zip(alto, vals)], color="k", lw=0.7, drawstyle="steps-mid")
    b.set_xlabel("a (w₁ = 77, w₂ = −45)")
    b.set_ylabel("(p ≫ 18) − w₁a")
    b.set_yticks([-1, 0])
    b.set_ylim(-1.5, 0.5)
    guardar(fig, "empaquetado")


@grafica
def grupo():
    fig, (a, b) = panel()
    n = np.arange(1, 11)
    a.bar(n, n, 0.6, color=[G2 if v <= 7 else "k" for v in n], ec="k", lw=0.4)
    a.axhline((2 ** 17 - 1) / 2 ** 14, color="k", ls="--", lw=0.7)
    a.text(0.5, 8.3, "(2¹⁷ − 1)/2¹⁴", fontsize=7)
    a.set_xticks(n)
    a.set_xlabel("productos por grupo n")
    a.set_ylabel("peor suma baja (× 2¹⁴)")
    bits = np.arange(16, 25)
    b.plot(bits, [((1 << (k - 1)) - 1) // (1 << 14) for k in bits], "o-", ms=2.5, color="k")
    b.plot(18, 7, "o", ms=5, mfc="none", mec="k")
    b.set_yscale("log", base=2)
    b.set_xlabel("bits de la parte baja")
    b.set_ylabel("productos por grupo")
    b.yaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "grupo", comas=False)


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
