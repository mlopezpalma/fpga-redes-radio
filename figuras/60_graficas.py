"""Gráficas pequeñas del capítulo 60: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap60.py (teoría), de evidencia/60-sim.json (modelos bit a bit) y de las trazas del banco.
Salida: png/60-g-<nombre>.png.   Uso: python figuras/60_graficas.py [nombre ...]
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from scipy import stats  # noqa: E402

from calculos import cap60 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
SIM = C.leer("60-sim.json") or {}
BANCO = C.leer("trazas/60b-banco.json") or {}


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
    fig.savefig(PNG / f"60-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def barrido():
    fig, (a, b) = panel()
    c = BANCO.get("ciclos", [])
    td = float(np.median([x["mascara"] for x in c]))
    dt = [q - p for x in c for p, q in zip([x["mascara"]] + x["cls"][:-1], x["cls"])]
    tc = float(np.median(dt))
    n = np.arange(0, 16)
    a.plot(n, (td + n * tc) / 1e3, "k", label="ecuación")
    xs = [len(x["cls"]) for x in c]
    ys = [x["fin"] / 1e3 for x in c]
    a.plot(xs, ys, "o", ms=3, mfc="white", mec="k", label="banco\n(FPGA simulada)")
    a.set_xlabel("canales ocupados n")
    a.set_ylabel("ciclos del barrido (miles)")
    a.set_ylim(top=170)
    a.legend(loc="upper left", fontsize=7)
    fk = C.f_kria()
    for f, est, et in ((fk * 1e6, "-", f"{fk:g} MHz (Kria)"), (61.44e6, "--", "61,44 MS/s"), (4e6, ":", "4 MS/s (Pluto por USB)")):
        b.semilogy(n, (td + n * tc) / f * 1e3, "k" + est, label=et)
    b.set_xlabel("canales ocupados n")
    b.set_ylabel("duración (ms)")
    b.set_ylim(top=3e3)
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "barrido")


@grafica
def gamma():
    z = SIM["ruido"]
    fig, (a, b) = panel()
    e1 = np.array(z["bordes1"])
    a.bar(e1[:-1], z["hist1"], width=np.diff(e1), align="edge", color=G2, edgecolor="none", label="FFT del ruido")
    y = np.linspace(0, 6, 300)
    a.plot(y, np.exp(-y), "k", label="$e^{-y}$ (M = 1)")
    a.set_xlabel(r"$y = |X[k]|^2/\theta$")
    a.set_ylabel("densidad")
    a.legend()
    e8 = np.array(z["bordes8"])
    b.bar(e8[:-1], z["hist8"], width=np.diff(e8), align="edge", color=G2, edgecolor="none", label="espectrómetro")
    y = np.linspace(0, 24, 300)
    b.plot(y, stats.gamma.pdf(y, 8), "k", label="Gamma(8)")
    b.set_xlabel(r"$Y/\theta$, suma de M = 8 tramas")
    b.legend()
    guardar(fig, "gamma")


@grafica
def fijo():
    fig, (a, b) = panel()
    err = np.linspace(-2, 3, 200)
    for m, est in ((1, "--"), (8, "-")):
        g = C.g_fijo(1e-3, m)
        a.semilogy(err, [C.pfa_fijo(g / 10 ** (e / 10), m) for e in err], "k" + est, label=f"M = {m}")
    a.axhline(1e-3, color=G1, lw=0.5)
    a.set_xlabel("ruido real − supuesto (dB)")
    a.set_ylabel("Pfa por bin")
    a.legend()
    g = np.linspace(0, 30, 300)
    for m, est in ((1, "--"), (8, "-")):
        b.semilogy(g, [C.pfa_fijo(x, m) for x in g], "k" + est, label=f"M = {m}")
    b.set_ylim(1e-6, 1.5)
    b.set_xlabel(r"umbral $\gamma/\theta$")
    b.legend()
    guardar(fig, "fijo")


@grafica
def cfar():
    fig, (a, b) = panel()
    t = np.linspace(0.05, 2.0, 300)
    a.semilogy(t, [C.pfa_cfar(x, 1) for x in t], "k--", label="M = 1")
    t8 = np.linspace(0.05, 0.6, 300)
    a.semilogy(t8, [C.pfa_cfar(x) for x in t8], "k", label="M = 8")
    a.set_ylim(1e-6, 1.2)
    a.set_xlabel("t")
    a.set_ylabel("Pfa por bin")
    a.legend()
    p = SIM["pfa"]
    tq = np.array(p["tq"][:-1])
    b.semilogy(tq / 256, [C.pfa_cfar(x) for x in tq / 256], "k", label="ecuación")
    b.semilogy(tq / 256, p["pfa"][:-1], "o", ms=2.5, mfc="white", mec="k", label="modelo de 60a")
    b.set_xlabel("t = TQ/256 (M = 8, 2H = 8)")
    b.legend()
    guardar(fig, "cfar")


@grafica
def perdida():
    fig, (a, b) = panel()
    h2 = np.array([2, 4, 8, 16, 32, 64, 128])
    for m, est, mk in ((1, "--", "s"), (8, "-", "o")):
        al = [C.alfa_cfar(1e-3, m, int(x)) / m for x in h2]
        a.semilogx(h2, al, "k" + est, marker=mk, ms=2.5, mfc="white", label=f"M = {m}")
        a.axhline(C.g_fijo(1e-3, m) / m, color=G1, lw=0.6, ls=est)
    a.set_xlabel("celdas de referencia 2H")
    a.set_ylabel(r"umbral medio / $M\theta$")
    a.legend()
    for m, est in ((1, "--"), (8, "-")):
        perd = [10 * math.log10(C.alfa_cfar(1e-3, m, int(x)) / C.g_fijo(1e-3, m)) for x in h2]
        b.semilogx(h2, perd, "k" + est, label=f"M = {m}")
    b.set_xlabel("celdas de referencia 2H")
    b.set_ylabel("pérdida CFAR (dB)")
    b.legend()
    guardar(fig, "perdida")


@grafica
def pd():
    fig, (a, b) = panel()
    t = C.CF.TQ / 256
    sdb = np.linspace(-6, 10, 300)
    s = 10 ** (sdb / 10)
    a.plot(sdb, [C.pd_gauss(t, x) for x in s], "k", label="M = 8")
    a.plot(sdb, [C.pd_gauss(C.umbral(1e-3, 1, 8), x, 1) for x in s], "k--", label="M = 1")
    a.set_xlabel("SNR por bin s (dB)")
    a.set_ylabel("Pd por bin")
    a.legend(loc="lower right")
    snr = np.linspace(-8, 8, 300)
    for bins, est in ((2, ":"), (3, "-"), (4, "--")):
        b.plot(snr, [C.pd_canal(t, 10 ** (x / 10), bins) for x in snr], "k" + est, label=f"{bins} bins")
    b.set_xlabel("SNR del canal (dB)")
    b.set_ylabel("Pd del canal")
    b.legend(loc="lower right")
    guardar(fig, "pd")


@grafica
def curtosis():
    fig, (a, b) = panel()
    sdb = np.linspace(-10, 25, 300)
    s = 10 ** (sdb / 10)
    for k, est, et in ((1, "-", "κ = 1: FM, LoRa"), (2, "--", "κ = 2: OFDM")):
        a.plot(sdb, C.curtosis_ruido(k, s), "k" + est, label=et)
    r = SIM.get("rasgos", {})
    if r:
        cen = [np.mean(t) for t in r["tramos"]]
        for nombre, mk in (("FM", "o"), ("OFDM", "s"), ("LoRa", "^")):
            f2 = np.array(r["medias"][nombre][2])
            a.plot(cen, 2 ** (f2 / 64), mk, ms=2.5, mfc="white", mec="k", label=nombre + " (rasgo f2)")
    a.set_xlabel("SNR del canal (dB)")
    a.set_ylabel("curtosis κ")
    a.legend(fontsize=7, loc="center right")
    for nombre, mk in (("AM", "o"),):
        if r:
            f0 = np.array(r["medias"][nombre][0])
            b.plot(cen, 2 ** ((f0 - 255) / 32), mk, ms=2.5, mfc="white", mec="k", label="AM (rasgo f0)")
    b.plot(sdb, s / (1 + s), "k", label="S/(S + N)")
    b.set_xlabel("SNR del canal (dB)")
    b.set_ylabel(r"$|\Sigma x^2| / \Sigma |x|^2$")
    b.legend(loc="lower right")
    guardar(fig, "curtosis")


@grafica
def modulo():
    fig, (a, b) = panel()
    th = np.linspace(0, 90, 500)
    a.plot(th, 100 * C.modulo_err(np.radians(th)), "k")
    a.axhline(0, color=G1, lw=0.5)
    a.set_xlabel("ángulo (grados)")
    a.set_ylabel("error de máx + 3/8 mín (%)")
    m = np.linspace(0, 1, 300)
    b.plot(m, np.log2(1 + m), "k", label=r"$\log_2(1+m)$")
    b.plot(m, m, "k--", label="m (Mitchell)")
    b.fill_between(m, m, np.log2(1 + m), color=G2)
    b.set_xlabel("mantisa m")
    b.legend(loc="lower right")
    guardar(fig, "modulo")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
