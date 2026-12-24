"""Gráficas pequeñas del capítulo 6: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap06.py (colocador de juguete, evidencia de las placas y del barrido de anchos del contador).
Salida: png/06-g-<nombre>.png.   Uso: python figuras/06_graficas.py [nombre ...]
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

from calculos import cap06 as C  # noqa: E402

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
    fig.savefig(PNG / f"06-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def hpwl():
    fig, (a, b) = panel()
    pts = np.array([(1, 1), (4, 2), (2, 4), (3, 3)])
    a.add_patch(plt.Rectangle((1, 1), 3, 3, fc="0.92", ec=G1, ls="--", lw=0.7))
    for x, y in pts:
        a.add_patch(plt.Rectangle((x - 0.2, y - 0.2), 0.4, 0.4, fc="white", ec="k", lw=0.7, zorder=3))
    a.plot([1, 1, 4, 4], [1, 2, 2, 2], "k", lw=0.8)
    a.plot([2, 2], [2, 4], "k", lw=0.8)
    a.plot([2, 3, 3], [3, 3, 3], "k", lw=0.8)
    a.text(2.5, 0.55, "Δx = 3", ha="center")
    a.text(4.35, 2.5, "Δy = 3", va="center")
    a.set_xlim(0.3, 5.2)
    a.set_ylim(0.3, 4.6)
    a.set_aspect("equal")
    a.set_xticks([])
    a.set_yticks([])
    a.set_title("HPWL = 6; cable real = 7", fontsize=7)
    # por red: colocación inicial y final del colocador de juguete
    c, _, pos = C.recocido()
    redes = C.red_juguete()
    rng = np.random.default_rng(6)
    sitios = [(x, y) for x in range(6) for y in range(6)]
    orden = rng.permutation(len(sitios))
    pos0 = {i: sitios[k] for i, k in enumerate(orden) if i < 16}

    def por_red(p):
        return [C.hpwl(p, [r]) for r in redes]
    h0, h1 = por_red(pos0), por_red(pos)
    x = np.arange(len(redes))
    b.bar(x - 0.2, h0, 0.4, color=G2, label=f"inicial (Σ = {sum(h0)})")
    b.bar(x + 0.2, h1, 0.4, color="k", label=f"tras el recocido (Σ = {sum(h1)})")
    b.set_xlabel("red")
    b.set_ylabel("HPWL")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "hpwl")


@grafica
def metropolis():
    fig, (a, b) = panel()
    d = np.linspace(-2, 6, 400)
    for T, ls in ((0.5, ":"), (1.0, "--"), (2.0, "-")):
        a.plot(d, np.minimum(1, np.exp(-d / T)), "k", ls=ls, label=f"T = {coma(T)}")
    a.axvline(0, color=G2, lw=0.5)
    a.set_xlabel("ΔC (empeora a la derecha)")
    a.set_ylabel("probabilidad de aceptar")
    a.legend(loc="upper right")
    T = np.linspace(0.05, 4, 200)
    for dc, ls in ((1, "-"), (4, "--")):
        b.plot(T, np.exp(-dc / T), "k", ls=ls, label=f"ΔC = {dc}")
    b.set_xlabel("temperatura T")
    b.set_ylabel("P(aceptar)")
    b.legend(loc="lower right")
    guardar(fig, "metropolis")


@grafica
def camino():
    ev = C.leer("06a-placas.json")
    fig, axs = panel()
    for a, p, nom in zip(axs, ("icebreaker", "colorlight_i5"), ("iCE40 UP5K a 12 MHz", "ECP5 a 25 MHz")):
        tot = {"clk-to-q": 0, "logic": 0, "routing": 0, "setup": 0}
        for t, v in ev[p]["camino"]:
            tot[t] += v
        per = 1e3 / ev[p]["reloj_mhz"]
        x = 0
        for t, col, lab in (("clk-to-q", "k", "$t_{cq}$"), ("logic", G1, "lógica"), ("routing", "0.82", "rutado"),
                            ("setup", "white", "$t_{su}$")):
            a.barh(0, tot[t], left=x, color=col, ec="k", lw=0.4, height=0.5, label=lab)
            x += tot[t]
        a.barh(0, per - x, left=x, color="none", ec=G1, ls="--", lw=0.5, height=0.5)
        a.text((x + per) / 2, 0.42, f"holgura {coma(round(per - x, 1))} ns", ha="center", fontsize=7)
        a.axvline(per, color="k", lw=0.8)
        a.text(per * 0.98, -0.45, "$T_{clk}$", ha="right", fontsize=7)
        a.set_xlim(0, per * 1.05)
        a.set_ylim(-1.3, 0.65)
        a.set_yticks([])
        a.set_xlabel("ns")
        a.set_title(nom, fontsize=7)
    axs[0].legend(loc="lower left", ncol=4, fontsize=7, handlelength=1, columnspacing=0.8)
    guardar(fig, "camino")


@grafica
def acarreo():
    aj = C.ajuste_acarreo()
    fig, (a, b) = panel()
    ww = np.linspace(0, 66, 100)
    for fam, m in (("ice40", "o"), ("ecp5", "s")):
        r = aj[fam]
        a.plot(r["w"], r["t"], m, ms=3, mfc="white", mec="k", mew=0.6, label=fam.upper().replace("ICE40", "iCE40"))
        a.plot(ww, r["t0"] + r["tc"] * ww, color=G1, lw=0.6)
    a.set_xlabel("W (bits)")
    a.set_ylabel("1/Fmax (ns)")
    a.legend(loc="upper left")
    r = aj["ecp5"]
    res = r["t"] - (r["t0"] + r["tc"] * r["w"])
    b.axhline(0, color=G2, lw=0.5)
    b.plot(r["w"], res, "ks", ms=3, mfc="white", mew=0.6)
    b.set_xlabel("W (bits)")
    b.set_ylabel("residuo ECP5 (ns)")
    guardar(fig, "acarreo")


@grafica
def divisor():
    fig, (a, b) = panel()
    T = np.logspace(-3, 0, 400)
    for f, ls, nom in ((12e6, ":", "12 MHz"), (27e6, "--", "27 MHz"), (100e6, "-", "100 MHz")):
        a.plot(T * 1e3, np.ceil(np.log2(f * T)), "k", ls=ls, label=nom, drawstyle="steps-post")
    a.set_xscale("log")
    a.set_xlabel("T (ms)")
    a.set_ylabel("bits N")
    a.legend(loc="upper left")
    f = 27e6
    N = np.arange(16, 25)
    b.semilogy(N, 2.0 ** N / f * 1e3, "ko", ms=3, mfc="white", mew=0.6)
    b.axhline(C.PASO_S * 1e3, color=G1, lw=0.6)
    b.axhline(C.REBOTE_S * 1e3, color=G1, lw=0.6, ls="--")
    b.text(16, C.PASO_S * 1e3 * 1.3, "paso 100 ms", fontsize=7)
    b.text(16, C.REBOTE_S * 1e3 * 1.3, "rebote 20 ms", fontsize=7)
    b.set_xlabel("bits N a 27 MHz")
    b.set_ylabel("$2^N/f_{clk}$ (ms)")
    guardar(fig, "divisor")


@grafica
def configuracion():
    ev = C.leer("06a-placas.json")
    fig, (a, b) = panel()
    f = np.logspace(5, 8, 100)
    nombres = {"icebreaker": ("iCE40 UP5K", ":"), "colorlight_i5": ("ECP5 25K", "--"),
               "tang_nano_20k": ("GW2AR-18", "-."), "kv260": ("K26", "-")}
    bits = {}
    for p, (nom, ls) in nombres.items():
        if p in ev and ev[p].get("bits_configuracion"):
            bits[nom] = ev[p]["bits_configuracion"]
            a.loglog(f / 1e6, bits[nom] / f, "k", ls=ls, label=nom)
    a.set_xlabel("$f$ del reloj de configuración (MHz), w = 1")
    a.set_ylabel("$t_{cfg}$ (s)")
    a.legend(loc="lower left", fontsize=7, handlelength=2.5)
    noms = list(bits)
    b.barh(range(len(noms)), [bits[n] / 1e6 for n in noms], color=G2, ec="k", lw=0.4)
    b.set_xscale("log")
    b.set_yticks([])
    for i, n in enumerate(noms):
        b.text(bits[n] / 1e6 * 1.15, i, n, va="center", fontsize=7)
    b.set_xlim(0.5, 400)
    b.set_xlabel("B (Mbit, medido)")
    guardar(fig, "configuracion")


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n]()
        print("ok", n)
