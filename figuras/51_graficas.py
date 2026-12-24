"""Gráficas pequeñas del capítulo 51: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap51.py (la red de dígitos de hdl/51a-neurona y su modelo bit a bit).
Salida: png/51-g-<nombre>.png.   Uso: python figuras/51_graficas.py [nombre ...]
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
from scipy import stats  # noqa: E402

from calculos import cap51 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.72"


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
    fig.savefig(PNG / f"51-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- la neurona
@grafica
def neurona():
    fig, (a, b) = panel(2)
    rng = np.random.default_rng(46)
    p = rng.normal(0, 1, (120, 2))
    w, b0 = np.array([1.0, 0.6]), -0.2
    cl = p @ w + b0 > 0
    a.plot(p[cl, 0], p[cl, 1], "o", ms=2.2, color="k")
    a.plot(p[~cl, 0], p[~cl, 1], "o", ms=2.2, mfc="white", mec=G1, mew=0.6)
    x = np.linspace(-2.5, 2.5, 2)
    a.plot(x, -(w[0] * x + b0) / w[1], color="k", lw=0.8)
    a.annotate("", (0.6 + w[0] * 0.7, 0.0 + w[1] * 0.7), (0.6, 0.0),
               arrowprops={"arrowstyle": "->", "lw": 0.8})
    a.text(1.4, 0.65, "w", fontsize=7)
    a.set_xlim(-2.5, 2.5)
    a.set_ylim(-2.5, 2.5)
    a.set_xlabel("x₁")
    a.set_ylabel("x₂")
    u = np.linspace(-6, 6, 400)
    b.plot(u, np.maximum(u, 0) / 6, color="k", label="ReLU (÷6)")
    b.plot(u, 1 / (1 + np.exp(-u)), color=G1, ls="--", label="sigmoide")
    b.plot(u, np.clip(u, 0, 4) / 6, color=G2, lw=1.6, label="ReLU con techo")
    b.set_xlabel("u = w·x + b")
    b.set_ylabel("φ(u)")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "neurona")


@grafica
def macs():
    fig, a = panel(1)
    n = int(C.red()["W1"].size + C.red()["W2"].size)
    P = np.logspace(0, math.log10(4096), 60)
    for f, ls, et in ((100e6, "-", "100 MHz"), (300e6, "--", "300 MHz")):
        a.loglog(P, np.ceil(n / P) / f * 1e6, color="k" if ls == "-" else G1, ls=ls, label=et)
    a.loglog([1], [n / 100e6 * 1e6], "o", ms=3.5, color="k")
    a.annotate("51a: un MAC", (1, n / 100e6 * 1e6), xytext=(3, 30), fontsize=7)
    a.axvline(n, color=G2, lw=0.6)
    a.text(n * 0.9, 0.15, f"P = {n}", ha="right", fontsize=7, color=G1)
    a.set_xlabel("MAC en paralelo, P")
    a.set_ylabel("tiempo por imagen (µs)")
    a.legend(loc="lower left")
    guardar(fig, "macs")


@grafica
def tabla():
    fig, a = panel(1)
    L = np.array([4, 8, 16, 32, 64, 128, 256, 512])
    for met, mk, et in (("tabla", "o", "tabla (h/8)"), ("lineal", "s", "tramos (h²/48√3)")):
        med = [C.error_sigmoide(int(k), met, n=40001) for k in L]
        a.loglog(L, [C.cota_sigmoide(int(k), met) for k in L], color="k" if met == "tabla" else G1, lw=0.8)
        a.loglog(L, med, mk, ms=3, mfc="white", mec="k", label=et)
    a.axhline(1 / 512, color=G2, ls=":", lw=0.8)
    a.text(5, 1 / 512 * 1.4, "½ LSB de 8 bits", fontsize=7, color=G1)
    a.set_xlabel("tramos L en [−8, 8)")
    a.set_ylabel("error máximo")
    a.legend(loc="lower left")
    guardar(fig, "tabla")


@grafica
def afin():
    fig, a = panel(1)
    al, be, b = -1.2, 3.0, 3
    s, z = C.NEU.escala_punto_cero(al, be, b)
    x = np.linspace(-1.8, 3.6, 2000)
    q = np.array([C.NEU.cuantifica(v, s, z, b) for v in x])
    a.plot(x, x, color=G2, lw=0.7, ls="--")
    a.plot(x, s * (q - z), color="k", lw=0.9)
    lv = s * (np.arange(2 ** b) - z)
    a.plot(lv, lv, "o", ms=2.5, color="k")
    a.plot([0], [0], "o", ms=5, mfc="none", mec="k", mew=0.8)
    a.annotate(f"q = z = {z}: el cero es exacto", (0, 0), xytext=(0.5, -1.3), fontsize=7,
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    for v in (al, be):
        a.axvline(v, color=G2, lw=0.5)
    a.set_xlabel("x real")
    a.set_ylabel("x̂ = s(q − z)")
    guardar(fig, "afin")


@grafica
def escala():
    fig, (a, b) = panel(2)
    al, be = -1.2, 3.0
    x = np.linspace(-2.0, 3.8, 4000)
    for bits, col in ((3, "k"), (5, G1)):
        s, z = C.NEU.escala_punto_cero(al, be, bits)
        q = np.array([C.NEU.cuantifica(v, s, z, bits) for v in x])
        a.plot(x, s * (q - z) - x, color=col, lw=0.7, label=f"{bits} bits")
    a.axvspan(al, be, color="0.93", lw=0)
    a.set_xlabel("x real")
    a.set_ylabel("error x̂ − x")
    a.legend(loc="lower left")
    bits = np.arange(2, 9)
    s = (be - al) / (2.0 ** bits - 1)
    b.semilogy(bits, s ** 2 / 12, "o-", color="k", ms=3, label="s²/12")
    b.set_xlabel("bits b")
    b.set_ylabel("varianza granular")
    b.legend()
    guardar(fig, "escala")


@grafica
def recorte():
    fig, (a, b) = panel(2)
    c, bits = 1.5, 3
    w = np.linspace(-4, 4, 800)
    p = stats.norm.pdf(w)
    a.plot(w, p, color="k", label="p(w)")
    m = np.abs(w) > c
    t = 10 * (np.abs(w) - c) ** 2 * p
    a.fill_between(w, 0, t, where=m, color=G2, lw=0, label="10·(|w| − c)² p(w)")
    a.legend(loc="upper left", fontsize=7)
    for v in (-c, c):
        a.axvline(v, color=G1, ls="--", lw=0.6)
    a.text(c + 0.1, 0.2, "+c", fontsize=7)
    a.text(-c - 0.6, 0.2, "−c", fontsize=7)
    a.set_ylim(0, 0.55)
    a.set_xlabel("w / σ")
    a.set_ylabel("densidad")
    cs = np.linspace(0.6, 4.5, 120)
    s = cs / (2 ** (bits - 1) - 1)
    gran = s ** 2 / 12 * (1 - 2 * stats.norm.sf(cs))
    tot = np.array([C.mse_recorte(v, bits) for v in cs])
    b.semilogy(cs, gran, color=G1, ls="--", label="granular")
    b.semilogy(cs, tot - gran, color=G1, ls=":", label="recorte")
    b.semilogy(cs, tot, color="k", label="total")
    co, mo = C.recorte_optimo(bits)
    b.plot([co], [mo], "o", ms=3.5, color="k")
    b.set_ylim(1e-3, 1)
    b.set_xlabel("c / σ (3 bits)")
    b.set_ylabel("ECM / σ²")
    b.legend(loc="upper right")
    guardar(fig, "recorte")


@grafica
def binario():
    fig, (a, b) = panel(2)
    W = C.red()["W1"].ravel()
    al = np.abs(W).mean()
    a.hist(W, bins=60, color=G2, edgecolor="none")
    for v in (-al, al):
        a.axvline(v, color="k", lw=0.9)
    a.text(al * 1.1, a.get_ylim()[1] * 0.85, "±α = ±E|w|", fontsize=7)
    a.set_xlabel("pesos de la capa oculta")
    a.set_ylabel("cuántos")
    x = np.linspace(0.2, 1.6, 200)
    b.plot(x, 1 - 2 * x * math.sqrt(2 / math.pi) + x ** 2, color="k", label="normal")
    b.plot(x, 1 - 2 * x / math.sqrt(2) + x ** 2, color=G1, ls="--", label="Laplace")
    b.plot([math.sqrt(2 / math.pi)], [1 - 2 / math.pi], "o", ms=3.5, color="k")
    b.plot([1 / math.sqrt(2)], [0.5], "o", ms=3.5, color=G1)
    b.set_xlabel("α / σ")
    b.set_ylabel("ECM / σ²")
    b.legend(loc="upper center")
    guardar(fig, "binario")


@grafica
def propaga():
    fig, (a, b) = panel(2)
    R = C.red()
    _, _, Xp, _ = C.datos()
    W = R["W1"]
    viva = np.abs(W).max(1) > 0.5          # fuera las neuronas muertas (pesos ≈ 0)
    for bits, mk in ((4, "o"), (6, "s")):
        s_w = np.abs(W).max() / (2 ** (bits - 1) - 1)
        s_x = 1 / (2 ** bits - 1)
        Wq = s_w * np.round(W / s_w)
        Xq = s_x * np.round(Xp / s_x)
        e = (Xq @ Wq.T - Xp @ W.T)[:, viva]
        med = (e ** 2).mean(0)
        teo = (Xp ** 2).sum(1).mean() * s_w ** 2 / 12 + (W[viva] ** 2).sum(1) * s_x ** 2 / 12
        b.loglog(teo, med, mk, ms=2.8, mfc="white", mec=G1, mew=0.6, label=f"{bits} bits, cada neurona")
        b.loglog([teo.mean()], [med.mean()], mk, ms=5, color="k")
        if bits == 4:
            sig = math.sqrt(teo.mean())
            a.hist(e.ravel() / sig, bins=60, range=(-4, 4), density=True, color=G2, edgecolor="none")
            u = np.linspace(-4, 4, 200)
            a.plot(u, stats.norm.pdf(u), color="k", lw=0.8)
    a.set_xlabel("Δy / σ teórica (4 bits)")
    a.set_ylabel("densidad")
    lim = np.array([3e-4, 3e-2])
    b.loglog(lim, lim, color=G1, lw=0.7)
    b.set_xlabel("σ²_Δy teórica")
    b.set_ylabel("medida")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "propaga")


@grafica
def cresta():
    fig, a = panel(1)
    kw, _ = C.cresta()
    bits = np.arange(2, 9)
    for k, ls, et in ((math.sqrt(3), ":", "κ = √3 (uniforme)"), (kw, "-", f"κ = {coma(round(kw, 1))} (pesos de la red)"),
                      (8.0, "--", "κ = 8")):
        a.plot(bits, C.sqnr_cresta(bits, k), color="k" if ls == "-" else G1, ls=ls, label=et)
    med = [C.sqnr_capa(bw=int(b))[0] for b in bits]
    a.plot(bits, med, "o", ms=3, mfc="white", mec="k", label="medida en la capa")
    a.set_xlabel("bits de los pesos")
    a.set_ylabel("SQNR (dB)")
    a.legend(loc="upper left")
    guardar(fig, "cresta")


@grafica
def acumulador():
    fig, a = panel(1)
    N = 2 ** np.arange(0, 13)
    for bw, ls in ((8, "-"), (4, "--"), (2, ":")):
        a.semilogx(N, bw + bw + np.ceil(np.log2(N)), color="k", ls=ls, label=f"peor caso {bw} × {bw}")
    _, acc = C.capa_entera(C.datos()[2])
    xq = np.round(C.datos()[2] * 255)
    sp = math.sqrt(np.mean(xq ** 2) * np.mean(np.array(C.red()["q"]["w1"], dtype=float) ** 2))
    a.semilogx(N, np.ceil(np.log2(6 * sp * np.sqrt(N))) + 1, color=G1, lw=1.4, label="6σ, red real")
    yq = acc - np.array(C.red()["q"]["b1"])
    a.semilogx([64], [int(np.abs(yq).max()).bit_length() + 1], "o", ms=4, mfc="white", mec="k",
               label="medido (red, N = 64)")
    a.set_xlabel("entradas por neurona, N")
    a.set_ylabel("bits del acumulador")
    a.legend(loc="upper left", ncol=2)
    a.set_ylim(2, 38)
    guardar(fig, "acumulador")


@grafica
def requant():
    fig, (a, b) = panel(2)
    q = C.red()["q"]
    acc = np.linspace(-60000, 260000, 3000).astype(np.int64)
    y = [C.NEU.requant(int(v), q["m0"], q["desp"]) for v in acc]
    a.plot(acc / 1000, y, color="k")
    a.axhline(255, color=G2, lw=0.5)
    a.set_xlabel("acumulador (miles)")
    a.set_ylabel("y (8 bits)")
    a.text(-55, 200, "ReLU: 0", fontsize=7)
    a.text(60, 230, "techo: 255", fontsize=7)
    h, _ = C.capa_entera(C.datos()[2])
    b.hist(h.ravel(), bins=np.arange(0, 257, 4), color=G2, edgecolor="none", log=True)
    b.set_xlabel("salidas de la capa oculta")
    b.set_ylabel("cuántas")
    guardar(fig, "requant")


@grafica
def error_m():
    fig, a = panel(1)
    B = np.arange(1, 21)
    med = [C.error_m(int(b), n=3000) for b in B]
    a.semilogy(B, 2.0 ** -B, color="k", label="cota 2⁻ᴷ")
    a.semilogy(B, med, "o", ms=3, mfc="white", mec="k", label="medido, 3000 M al azar")
    a.set_xticks([1, 4, 8, 12, 16, 20])
    a.set_xlabel("bits de m₀, K")
    a.set_ylabel("error relativo de M")
    a.legend()
    guardar(fig, "error-m")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
