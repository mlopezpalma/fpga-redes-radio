"""Gráficas pequeñas del capítulo 23: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap23.py y de los modelos de hdl/23a-usb-linea y hdl/23b-can.
Salida: png/23-g-<nombre>.png.   Uso: python figuras/23_graficas.py [nombre ...]
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap23 as C  # noqa: E402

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


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if not a.axison:
            continue
        a.spines[["top", "right"]].set_visible(False)
        if comas and a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if comas and a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"23-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def relleno():
    fig, (a, b) = panel(2)
    ks = np.arange(3, 9)
    a.semilogy(ks, [C.relleno_teo_usb(k) for k in ks], "k-", label="k unos (USB)")
    a.semilogy(ks, [C.relleno_teo_can(k) for k in ks], "--", color=G1, label="k iguales (CAN)")
    a.semilogy(ks, [C.relleno_sim(lambda x, k=k: C.rellena_usb_k(x, k)) for k in ks], "o", ms=2.5, color="k")
    a.semilogy(ks, [C.relleno_sim(lambda x, k=k: C.rellena_can_k(x, k)) for k in ks], "s", ms=2.5, color=G1)
    a.plot([6], [C.relleno_teo_usb(6)], "o", ms=5, mfc="none", color="k")
    a.plot([5], [C.relleno_teo_can(5)], "s", ms=5, mfc="none", color=G1)
    a.set_xlabel("k: bits que disparan el relleno")
    a.set_ylabel("bits de relleno por bit")
    a.legend(loc="upper right", fontsize=7)
    rng = random.Random(4)
    n = np.arange(0, 401)
    bits = [rng.getrandbits(1) for _ in range(400)]
    acum = [len(C.USB.rellena(bits[:m])) - m for m in n]
    b.plot(n, n / 6, color=G2, label="peor, 1/6")
    b.plot(n, acum, "k", label="al azar")
    b.plot(n, n / 126, "--", color=G1, label="1/126")
    b.set_xlabel("bits de datos (USB)")
    b.set_ylabel("bits de relleno")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "relleno")


@grafica
def tolerancia():
    fig, (a, b) = panel(2)
    for N, m, g in ((4, "o-", "k"), (8, "s--", G1)):
        s = np.arange(0, N)
        a.plot(s, [100 * C.USB.tolerancia(N, x, 7)[0] for x in s], m, ms=2.5, color=g, label=f"ε₊, N = {N}")
        a.plot(s, [-100 * C.USB.tolerancia(N, x, 7)[1] for x in s], m, ms=2.5, color=g, mfc="white")
    a.axhline(0, color="0.8", lw=0.5)
    a.plot([2], [100 * C.USB.tolerancia()[0]], "o", ms=5, mfc="none", color="k")
    a.set_xlabel("muestra s (ciclos tras el cambio)")
    a.set_ylabel("ε admisible (%)")
    a.legend(loc="lower right", fontsize=7)
    L = np.arange(2, 13)
    p = [100 * C.USB.tolerancia(4, 2, x)[0] for x in L]
    q = [100 * C.USB.tolerancia(4, 2, x)[1] for x in L]
    b.fill_between(L, [-x for x in q], p, color="0.88", lw=0)
    b.plot(L, p, "k")
    b.plot(L, [-x for x in q], "k")
    b.axvline(7, color=G1, ls=":", lw=0.7)
    b.text(7.3, 12, "USB: L = 7", fontsize=7)
    b.axhspan(-0.25, 0.25, color=G1, lw=0)
    b.set_xlabel("L: bits sin cambio")
    b.set_ylabel("ε (%), N = 4, s = 2")
    guardar(fig, "tolerancia")


@grafica
def caudal_usb():
    fig, (a, b) = panel(2)
    P = np.arange(1, 65)
    ef = [C.caudal_trama(int(x), C.SOBRE_BULK_FS)[0] * 8 / C.FS_BPS for x in P]
    a.step(P, [100 * x for x in ef], "k", where="mid", label="enteras por trama")
    a.plot(P, 100 * P / (P + 13) * (C.FS_BPS * C.TRAMA_S / 8) * 8 / C.FS_BPS / 1, "--", color=G1,
           label="P/(P + 13)")
    a.plot([64], [100 * ef[-1]], "o", ms=3, color="k")
    a.set_xlabel("carga P (bytes)")
    a.set_ylabel("eficiencia bulk FS (%)")
    a.legend(loc="lower right", fontsize=7)
    n = [C.caudal_trama(int(x), C.SOBRE_BULK_FS)[1] for x in P]
    b.step(P, n, "k", where="mid")
    b.set_yscale("log")
    b.set_xlabel("carga P (bytes)")
    b.set_ylabel("transacciones por trama")
    guardar(fig, "caudal-usb")


@grafica
def pcie():
    fig, (a, b) = panel(2)
    P = np.logspace(np.log10(16), np.log10(4096), 80)
    for g, ls, lab in ((2, "-", "Gen 1-2 (8b/10b)"), (3, "--", "Gen 3+ (128b/130b)")):
        a.semilogx(P, [100 * C.eta_pcie(x, g) for x in P], ls, color="k" if g == 2 else G1, label=lab)
        a.axhline(100 * C.PCIE[g][1], color="k" if g == 2 else G1, lw=0.4, ls=":")
    for x in (128, 256):
        a.plot([x], [100 * C.eta_pcie(x, 3)], "o", ms=2.5, color=G1)
    a.set_xlabel("carga útil P (bytes)")
    a.set_ylabel("eficiencia (%)")
    a.legend(loc="lower right", fontsize=7)
    sob = [C.CAB3 + C.PCIE[2][2], C.CAB4 + C.PCIE[2][2], C.CAB3 + C.PCIE[3][2], C.CAB4 + C.PCIE[3][2]]
    nombres = ["G1-2\n3 DW", "G1-2\n4 DW", "G3+\n3 DW", "G3+\n4 DW"]
    b.bar(range(4), sob, color=[G2, G2, "0.5", "0.5"], width=0.6)
    for i, v in enumerate(sob):
        b.text(i, v + 0.5, str(v), ha="center", fontsize=7)
    b.set_xticks(range(4))
    b.set_xticklabels(nombres, fontsize=7)
    b.set_ylim(0, 30)
    b.set_ylabel("bytes fijos por TLP")
    guardar(fig, "pcie")


@grafica
def creditos():
    fig, (a, b) = panel(2)
    enl = C.caudal_pcie(256, 2, 4)
    cd = np.arange(1, 260)
    for t, ls in ((0.5e-6, "-"), (1e-6, "--"), (2e-6, ":")):
        a.plot(cd, [C.caudal_creditos(x, t, enl) / 1e9 for x in cd], ls, color="k",
               label=f"{coma(t * 1e6)} µs")
    a.set_xlabel("créditos de datos anunciados")
    a.set_ylabel("GB/s (Gen 2 × 4)")
    a.legend(loc="lower right", fontsize=7, title="ida y vuelta", title_fontsize=7)
    t = np.linspace(0.1e-6, 3e-6, 60)
    b.plot(t * 1e6, [enl * x / C.CREDITO for x in t], "k")
    b.set_xlabel("ida y vuelta (µs)")
    b.set_ylabel("créditos para llenar")
    guardar(fig, "creditos")


@grafica
def can_trama():
    fig, (a, b) = panel(2)
    n = np.arange(0, 9)
    a.plot(n, [C.bits_can(int(x), False) for x in n], "o-", ms=2.5, color=G1, label="sin relleno")
    a.plot(n, [C.bits_can(int(x), True) for x in n], "s-", ms=2.5, color="k", label="peor caso")
    a.plot(n, [C.bits_can(int(x), False) + (34 + 8 * x) / 30 for x in n], "--", color="k", lw=0.7,
           label="relleno medio")
    a.plot([8], [C.max_relleno_modelo(8) + 34 + 64 + 13], "^", ms=3, color="k")
    a.set_xlabel("bytes de datos n")
    a.set_ylabel("bits por trama")
    a.legend(loc="upper left", fontsize=7)
    b.plot(n, [100 * 8 * x / C.bits_can(int(x)) for x in n], "s-", ms=2.5, color="k")
    b.set_xlabel("bytes de datos n")
    b.set_ylabel("eficiencia en el peor caso (%)")
    guardar(fig, "can-trama")


@grafica
def can_tol():
    fig, (a, b) = panel(2)
    sjw = np.arange(1, 5)
    for nbt, m in ((10, "o-"), (16, "s--"), (25, "^:")):
        a.plot(sjw, [100 * C.CAN.tolerancia(4, 4, x, nbt)[1] for x in sjw], m, ms=2.5, color="k",
               label=f"NBT = {nbt}")
    a.set_xlabel("SJW (tq)")
    a.set_ylabel("df, condición II (%)")
    a.legend(loc="upper left", fontsize=7)
    ps = np.arange(1, 9)
    b.plot(ps, [100 * C.CAN.tolerancia(x, x, min(x, 4), 2 * x + 2)[0] for x in ps], "o-", ms=2.5,
           color="k", label="I")
    b.plot(ps, [100 * C.CAN.tolerancia(x, x, min(x, 4), 2 * x + 2)[1] for x in ps], "s--", ms=2.5,
           color=G1, label="II")
    b.set_xlabel("PS1 = PS2 (tq)")
    b.set_ylabel("df (%)")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "can-tol")


@grafica
def qspi():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.3, 1]})
    modos = list(C.QSPI_MODOS)
    for i, m in enumerate(modos):
        _, f, co, cd, ce, ln = C.QSPI_MODOS[m]
        partes = [co, cd, ce, 8 * 4 / ln]
        x0 = 0
        for j, p in enumerate(partes):
            a.barh(i, p, left=x0, color=["0.25", "0.5", "0.75", "white"][j], ec="k", lw=0.4)
            x0 += p
    a.set_yticks(range(len(modos)))
    a.set_yticklabels(modos, fontsize=7)
    a.invert_yaxis()
    a.set_xlabel("ciclos para leer 4 bytes")
    a.set_title("orden · dirección · espera · datos", fontsize=7)
    N = np.logspace(0, 4, 60)
    for m, ls in (("03h (1-1-1)", ":"), ("6Bh (1-1-4)", "--"), ("EBh (1-4-4)", "-")):
        b.semilogx(N, [C.caudal_qspi(x, m) / 1e6 for x in N], ls, color="k", label=m.split()[0])
    b.set_xlabel("bytes por lectura N")
    b.set_ylabel("MB/s")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "qspi", comas=False)


if __name__ == "__main__":
    for n in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[n]()
