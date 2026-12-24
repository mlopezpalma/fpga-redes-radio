"""Figuras grandes del capítulo 56: pesos binarios, umbrales, entrenamiento, precisión frente a bits,
coste del popcount, arquitectura de 56a y el diagrama de tiempos de su traza
(evidencia/trazas/56a-bnn-imagen.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/50-<nombre>.png.
Uso: python figuras/56_figuras.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap56 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
MARCAS = {"32": "o", "64": "s", "128": "^", "256": "D"}


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True, rect=(0, 0, 1, 1)):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4, rect=rect)
    fig.savefig(PNG / f"56-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- la red entrenada
@figura
def pesos():
    W1, T, _ = C.red()
    g = C.flotante()[f"g_{C.BNN.N1}"]
    fig, ejes = plt.subplots(2, 8, figsize=(5.4, 1.95))
    for k, a in enumerate(ejes.ravel()):
        j = k * (C.BNN.N1 // 16)
        a.imshow(W1[j].reshape(28, 28), cmap="gray_r", vmin=0, vmax=1, interpolation="nearest")
        a.set_xticks([])
        a.set_yticks([])
        a.set_title(f"j = {j}\nT = {T[j]}" + ("*" if g[j] < 0 else ""), fontsize=7)
    guardar(fig, "pesos", comas=False)


@figura
def umbrales():
    X, y = C.prueba()
    A = C.preactivaciones()
    W1, T, _ = C.red()
    g = C.flotante()[f"g_{C.BNN.N1}"]
    t = np.array([C.tau(j) for j in range(C.BNN.N1)])
    orden = [j for j in np.argsort(t) if g[j] > 0]
    elegidas = [orden[len(orden) // 10], C.neurona_ejemplo(), orden[9 * len(orden) // 10]]
    fig, ejes = plt.subplots(1, 3, figsize=(5.4, 1.9), sharey=True)
    for a, j in zip(ejes, elegidas):
        av = A[:, j]
        bins = np.arange(av.min() - 1, av.max() + 3, 6)
        a.hist(av[av < t[j]], bins=bins, color=G2, label="h = −1")
        a.hist(av[av >= t[j]], bins=bins, color="0.3", label="h = +1")
        a.axvline(t[j], color="k", ls="--", lw=0.8)
        a.set_title(f"neurona {j}: τ = {t[j]:.1f}, T = {T[j]}".replace(".", ","), fontsize=7)
        a.set_xlabel("a = 2·pc − 784")
    ejes[0].set_ylabel("imágenes de prueba")
    ejes[0].legend(loc="upper left")
    guardar(fig, "umbrales")


@figura
def entrenamiento():
    R = C.res()["redes"]
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    for n1, d in R.items():
        ep = [c["epoca"] for c in d["curva"]]
        a.plot(ep, [c["perdida"] for c in d["curva"]], marker=MARCAS[n1], ms=2.5, color="k", lw=0.6,
               label=f"N₁ = {n1}")
        b.plot(ep, [100 * c["prec_prueba"] for c in d["curva"]], marker=MARCAS[n1], ms=2.5, color="k",
               lw=0.6)
    b.axhline(100 * C.res48()["ptq"]["8"], color=G1, ls="--", lw=0.8)
    b.text(1, 100 * C.res48()["ptq"]["8"] + 0.3, "53a, 8 bits", fontsize=7, color=G1)
    a.set_xlabel("época")
    a.set_ylabel("entropía cruzada")
    fig.legend(*a.get_legend_handles_labels(), loc="upper center", ncol=4)
    b.set_xlabel("época")
    b.set_ylabel("precisión en prueba (%)")
    guardar(fig, "entrenamiento", rect=(0, 0, 1, 0.9))


@figura
def precision():
    R48, R = C.res48(), C.res()["redes"]
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.1), gridspec_kw={"width_ratios": [1.2, 1]})
    bits = [8, 6, 5, 4, 3, 2]
    a.plot(bits, [100 * R48["ptq"][str(k)] for k in bits], "s--", ms=3, color=G1, label="PTQ (cap. 53)")
    a.plot(bits, [100 * R48["qat"][str(k)] for k in bits], "o-", ms=3, color="k", label="QAT (cap. 53)")
    a.plot([1], [100 * R["32"]["prec"]], "^", ms=5, color="k", label="binaria, este capítulo")
    a.axhline(100 * R48["prec_float"], color=G2, lw=0.6)
    a.text(4.6, 100 * R48["prec_float"] + 1.5, "coma flotante", fontsize=7, color=G1)
    a.set_xlabel("bits de pesos y activaciones (784-32-10)")
    a.set_ylabel("precisión en MNIST (%)")
    a.set_xticks([1, 2, 3, 4, 5, 6, 8])
    a.set_ylim(0, 100)
    a.legend(loc="lower right")
    n = [int(k) for k in R]
    b.plot(n, [100 * R[k]["prec"] for k in R], "^-", ms=3.5, color="k", label="binaria 784-N₁-10")
    b.axhline(100 * R48["ptq"]["8"], color=G1, ls="--", lw=0.8)
    b.axhline(100 * R48["ptq"]["4"], color=G1, ls=":", lw=0.8)
    b.text(n[0], 100 * R48["ptq"]["8"] + 0.25, "8 bits, N₁ = 32", fontsize=7, color=G1)
    b.text(n[-1], 100 * R48["ptq"]["4"] - 0.7, "4 bits (PTQ)", fontsize=7, color=G1, ha="right")
    b.set_xscale("log", base=2)
    b.set_xticks(n, [str(k) for k in n])
    b.set_xlabel("neuronas ocultas N₁")
    b.set_ylabel("precisión (%)")
    guardar(fig, "precision")


@figura
def popcount():
    M = C.medidas()
    ns = M["ns"]
    fig, ejes = plt.subplots(1, 3, figsize=(5.4, 1.95), sharey=True)
    for a, (fam, tit) in zip(ejes, (("ice40", "iCE40 (LUT4)"), ("ecp5", "ECP5 (LUT4)"),
                                   ("xilinx", "AMD (LUT6)"))):
        a.loglog(ns, [M["popcount_arbol"][fam][str(n)]["lut"] for n in ns], "o-", ms=3, color="k",
                 label="árbol (56a)")
        a.loglog(ns, [M["popcount_bucle"][fam][str(n)]["lut"] for n in ns], "s--", ms=3, color=G1,
                 mfc="white", label="bucle")
        a.loglog(ns, [C.arbol(n) for n in ns], color=G2, lw=0.8, label="2n − L − 2")
        a.set_title(tit, fontsize=7)
        a.set_xlabel("n (bits)")
        a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    ejes[0].set_ylabel("LUT")
    ejes[0].yaxis.set_major_formatter(plt.FuncFormatter(coma))
    ejes[0].legend(loc="upper left")
    guardar(fig, "popcount", comas=False)


# ---------------------------------------------------------------- arquitectura y tiempos
def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.7))
    a.set_xlim(-0.35, 13.55)
    a.set_ylim(0, 6.1)
    a.axis("off")
    a.text(-0.35, 4.75, "8 píxeles\n(bit 7)", fontsize=7, va="center")
    flecha(a, 0.8, 4.75, 1.2, 4.75)
    caja(a, 1.2, 4.25, 1.85, 1.0, "imagen\n49 × 16 bits")
    caja(a, 1.2, 2.85, 1.85, 1.0, "capa oculta\nh: N₁ bits")
    caja(a, 1.2, 1.2, 1.85, 1.2, "pesos (BRAM)\nP·S = 128 bits\npor palabra", gris="0.9")
    caja(a, 1.2, 0.1, 1.85, 0.8, "umbrales T", gris="0.9")
    for y in (4.75, 3.35, 1.8, 0.5):
        registro(a, 3.15, y - 0.3, 0.6)
    flecha(a, 3.05, 4.75, 3.15, 4.75)
    flecha(a, 3.05, 3.35, 3.15, 3.35)
    a.plot([3.33, 3.6, 3.6], [4.75, 4.75, 4.15], "k", lw=0.7)
    a.plot([3.33, 3.6, 3.6], [3.35, 3.35, 3.95], "k", lw=0.7)
    caja(a, 3.75, 3.7, 0.9, 0.7, "mux\ncapa", fs=7)
    a.plot([3.6, 3.75], [4.05, 4.05], "k", lw=0.7)
    flecha(a, 4.65, 4.0, 5.2, 4.0)
    a.plot([4.95, 4.95], [4.0, 2.9], "k", lw=0.7)
    flecha(a, 4.95, 2.9, 5.2, 2.9)
    a.text(4.7, 4.45, "x: S bits", fontsize=7)
    a.plot([3.33, 5.8], [1.8, 1.8], "k", lw=0.7)
    flecha(a, 5.8, 1.8, 5.8, 2.5)
    a.text(3.7, 1.95, "w: P × S bits", fontsize=7)
    for k, y in enumerate((3.6, 2.5)):
        caja(a, 5.2, y, 1.2, 0.8, "XNOR\nS bits", fs=7)
        flecha(a, 6.4, y + 0.4, 6.7, y + 0.4)
        caja(a, 6.7, y, 1.4, 0.8, "popcount\nárbol de S", fs=7)
        flecha(a, 8.1, y + 0.4, 8.4, y + 0.4)
        caja(a, 8.4, y, 0.8, 0.8, "+", fs=9)
        registro(a, 9.35, y, 0.8)
        a.plot([9.53, 9.75, 9.75, 8.8, 8.8], [y + 0.4, y + 0.4, y - 0.15, y - 0.15, y], "k", lw=0.6)
    a.text(6.8, 2.1, "⋮  P = 8 carriles", fontsize=7)
    flecha(a, 9.75, 3.0, 10.05, 3.0)
    caja(a, 10.05, 2.3, 2.4, 1.8, "fin de pasada\ncapa 1:\nh = (cuenta ≥ T)\ncapa 2:\nz = cuenta", fs=7)
    a.plot([3.33, 10.6], [0.5, 0.5], "k", lw=0.7)
    flecha(a, 10.6, 0.5, 10.6, 2.3)
    a.plot([11.25, 11.25, 1.0, 1.0], [4.1, 5.35, 5.35, 3.35], "k", lw=0.6, ls="--")
    flecha(a, 1.0, 3.35, 1.2, 3.35)
    a.text(6.5, 5.42, "h: P bits por pasada", fontsize=7, ha="center")
    flecha(a, 12.45, 3.2, 12.7, 3.2)
    caja(a, 12.7, 2.7, 0.8, 1.0, "arg\nmax", fs=7)
    for x, tx in ((2.15, "etapa 0"), (4.2, "etapa 1: lectura"), (7.4, "etapa 2: suma"), (11.25, "etapa 3")):
        a.text(x, 5.75, tx, ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas_bnn():
    c = C.BNN
    fin1 = 98 + 3 + c.Q1 * c.C1
    ondas.dibujar("56a-bnn-imagen", PNG / "56-ondas.png",
                  [("clk", "reloj"), ("est", "bus"), ("q", "bus"), ("c", "bus"), ("v1", "bit"),
                   ("pri1", "bit"), ("ult1", "bit"), ("v2", "bit"), ("val_sal", "bit"), ("clase", "bus")],
                  desde=fin1 - 6, hasta=fin1 + 36, ancho_in=5.2, formato="d")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
        print("png/50-" + nombre + ".png")
