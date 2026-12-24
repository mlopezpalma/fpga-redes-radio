"""Figuras grandes del capítulo 51: arquitectura de 51a, diagrama de tiempos de su traza
(evidencia/trazas/51a-neurona-flujo.json), sigmoide por tabla y por tramos, recorte óptimo,
pesos de la red real, SQNR de la capa y exactitud frente a los bits.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/46-<nombre>.png.
Uso: python figuras/51_figuras.py [nombre ...]
"""
import math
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
from scipy import stats  # noqa: E402

from calculos import cap51 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"51-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.16, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- arquitectura de 51a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 16.6)
    a.set_ylim(0.0, 4.6)
    a.axis("off")
    y0 = 2.0
    # entradas
    a.text(0.0, y0 + 0.75, "x (8 b)", fontsize=7)
    a.text(0.0, y0 - 1.05, "w (8 b, ±)", fontsize=7)
    flecha(a, 0.45, y0 + 0.6, 1.0, y0 + 0.2)
    flecha(a, 0.45, y0 - 0.6, 1.0, y0 - 0.2)
    # etapa 1: x·w
    caja(a, 1.0, y0 - 0.4, 0.8, 0.8, "×", fs=10)
    a.text(1.4, y0 - 0.75, "DSP", ha="center", fontsize=7)
    registro(a, 2.0, y0 - 0.4, 0.8)
    flecha(a, 1.8, y0, 2.0, y0)
    flecha(a, 2.16, y0, 3.4, y0, "p, 17 b", 0.12)
    # etapa 2: acumulador
    caja(a, 3.4, y0 - 0.4, 0.8, 0.8, "+", fs=10)
    registro(a, 4.4, y0 - 0.4, 0.8)
    flecha(a, 4.2, y0, 4.4, y0)
    a.plot([4.56, 4.9, 4.9, 3.8, 3.8], [y0, y0, y0 + 1.0, y0 + 1.0, y0 + 0.4], color="k", lw=0.7)
    a.text(4.35, y0 + 1.12, "acc, o el sesgo si primero", ha="center", fontsize=7)
    a.text(4.5, y0 - 0.75, "acc, 25 b", ha="center", fontsize=7)
    flecha(a, 4.9, y0, 5.6, y0)
    # etapa 3: producto por m0
    caja(a, 5.6, y0 - 0.4, 0.8, 0.8, "×", fs=10)
    a.text(6.0, y0 + 0.6, "m₀, 16 b", ha="center", fontsize=7)
    flecha(a, 6.0, y0 + 0.5, 6.0, y0 + 0.4)
    a.text(6.0, y0 - 0.75, "DSP", ha="center", fontsize=7)
    registro(a, 6.6, y0 - 0.4, 0.8)
    flecha(a, 6.4, y0, 6.6, y0)
    flecha(a, 6.76, y0, 7.8, y0, "42 b", 0.12)
    # etapa 4: desplazamiento
    caja(a, 7.8, y0 - 0.4, 2.3, 0.8, "desplaza\ndesp − 1 bits", fs=7)
    registro(a, 10.3, y0 - 0.4, 0.8)
    flecha(a, 10.1, y0, 10.3, y0)
    flecha(a, 10.46, y0, 11.0, y0)
    # etapa 5: redondeo y recorte
    caja(a, 11.0, y0 - 0.4, 2.4, 0.8, "redondea,\nReLU y techo", fs=7)
    registro(a, 13.6, y0 - 0.4, 0.8)
    flecha(a, 13.4, y0, 13.6, y0)
    flecha(a, 13.76, y0, 14.5, y0)
    a.text(14.6, y0, "y (8 b)", va="center", fontsize=7)
    for k, xc in enumerate((2.08, 4.48, 6.68, 10.38, 13.68)):
        a.text(xc, 3.75, f"etapa {k + 1}", ha="center", fontsize=7, color=G1)
    a.text(8.0, 0.35, "val → v1 → fin2 (si ultimo) → v3 → v4 → val_sal: cinco ciclos de latencia",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas_neurona():
    ondas.dibujar("51a-neurona-flujo", PNG / "51-ondas-neurona.png",
                  [("clk", "reloj"), ("val", "bit"), ("primero", "bit"), ("ultimo", "bit"),
                   ("x", "bus"), ("w", "bus"), ("acc", "bus"), ("val_sal", "bit"), ("y", "bus")],
                  desde=0, hasta=20, formato="d")


# ---------------------------------------------------------------- sigmoide
@figura
def sigmoide():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    x = np.linspace(-8, 8, 4001)
    s = C.sigmoide(x)
    for L, ls in ((4, ":"), (8, "--"), (16, "-")):
        h = 16 / L
        k = np.floor((x + 8) / h)
        x0 = -8 + k * h
        t = C.sigmoide(x0 + h / 2)
        lin = C.sigmoide(x0) + (C.sigmoide(x0 + h) - C.sigmoide(x0)) * (x - x0) / h
        a.plot(x, t - s, color="k", ls=ls, lw=0.7, label=f"tabla, L = {L}")
        b.plot(x, lin - s, color="k", ls=ls, lw=0.7, label=f"tramos, L = {L}")
    for ax, L, met in ((a, 16, "tabla"), (b, 16, "lineal")):
        c = C.cota_sigmoide(L, met)
        ax.axhline(c, color=G2, lw=0.6)
        ax.axhline(-c, color=G2, lw=0.6)
        ax.set_xlabel("x")
        ax.legend(loc="lower right" if met == "tabla" else "lower left", fontsize=7)
    a.set_ylabel("aproximación − σ(x)")
    a.set_title("tabla (valor del centro)", fontsize=7.5)
    b.set_title("tramos lineales (cuerdas)", fontsize=7.5)
    guardar(fig, "sigmoide")


# ---------------------------------------------------------------- recorte óptimo
@figura
def recorte():
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    cs = np.linspace(0.5, 8, 160)
    for b, col in ((2, "k"), (3, "0.3"), (4, "0.5"), (8, "0.65")):
        for dist, ls in (("normal", "-"), ("laplace", "--")):
            m = np.array([C.mse_recorte(c, b, dist) for c in cs])
            a.semilogy(cs, m, color=col, ls=ls, lw=0.8, label=f"{b} bits" if dist == "normal" else None)
            co, mo = C.recorte_optimo(b, dist)
            a.plot([co], [mo], "o" if dist == "normal" else "s", ms=3.2, color=col,
                   mfc=col if dist == "normal" else "white")
    rng = np.random.default_rng(46)
    w = rng.normal(0, 1, 200000)
    cm = np.linspace(0.8, 6, 14)
    a.semilogy(cm, [C.mse_recorte_medido(c, 4, w) for c in cm], "x", ms=3.5, color="k",
               label="4 bits, 2·10⁵ muestras")
    a.plot([], [], color="k", ls="--", label="Laplace (guiones)")
    a.set_ylim(1e-5, 1)
    a.set_xlabel("umbral de recorte c / σ")
    a.set_ylabel("ECM / σ²")
    a.legend(loc="lower left", ncol=2, fontsize=7)
    guardar(fig, "recorte")


# ---------------------------------------------------------------- pesos de la red
@figura
def pesos():
    fig, a = plt.subplots(figsize=(5.0, 2.3))
    W = C.red()["W1"].ravel()
    sig = W.std()
    a.hist(W / sig, bins=120, density=True, color=G2, edgecolor="none", label="pesos de la capa oculta")
    u = np.linspace(-5, 5, 400)
    a.plot(u, stats.norm.pdf(u), color="k", lw=0.8, label="normal")
    a.plot(u, np.exp(-math.sqrt(2) * np.abs(u)) / math.sqrt(2), color="k", ls="--", lw=0.8, label="Laplace")
    mx = np.abs(W).max() / sig
    c = C.recorte_optimo(4, "laplace")[0]
    for v in np.arange(-7, 8) * mx / 7:
        a.plot([v, v], [-0.14, -0.04], color="k", lw=0.7)
    for v in np.arange(-7, 8) * c / 7:
        a.plot([v, v], [-0.34, -0.24], color=G1, lw=0.7)
    a.text(5.2, -0.09, "niveles de 4 bits, c = máx", fontsize=7, va="center")
    a.text(5.2, -0.29, f"niveles de 4 bits, c = {coma(round(c, 2))}σ", fontsize=7, va="center", color=G1)
    a.set_xlim(-5, 9.5)
    a.set_ylim(-0.4, 1.5)
    a.set_xlabel("w / σ")
    a.set_ylabel("densidad")
    a.legend(loc="upper right")
    guardar(fig, "pesos")


# ---------------------------------------------------------------- error en la capa
@figura
def sqnr_capa():
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    bits = np.arange(2, 11)
    for kw, mk, et in (({"bw": None}, "o", "solo pesos"), ({"bx": None}, "s", "solo entradas"),
                       ({"bw": None, "bx": None}, "^", "pesos y entradas")):
        med, teo = [], []
        for b in bits:
            m, t = C.sqnr_capa(**{k: int(b) for k in kw})
            med.append(m)
            teo.append(t)
        a.plot(bits, teo, color="k", lw=0.7)
        a.plot(bits, med, mk, ms=3.5, mfc="white", mec="k", label=et)
    a.set_xlabel("bits")
    a.set_ylabel("SQNR de y = W·x (dB)")
    a.legend(loc="upper left")
    guardar(fig, "sqnr-capa")


@figura
def exactitud():
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    bits = [1, 2, 3, 4, 5, 6, 8]
    a.axhline(100 * C.exactitud(), color=G2, lw=0.8)
    a.text(1.0, 100 * C.exactitud() + 1.5, "coma flotante", fontsize=7, color=G1)
    for kw, mk, ls, et in (({"bw": 1}, "o", "-", "pesos"), ({"ba": 1}, "s", "--", "activaciones"),
                           ({"bw": 1, "ba": 1}, "^", ":", "pesos y activaciones")):
        v = [100 * C.exactitud(**{k: b for k in kw}) for b in bits]
        a.plot(bits, v, mk, ls=ls, ms=3.5, mfc="white", mec="k", color="k", lw=0.7, label=et)
    rec = [100 * C.exactitud(bw=b, k=C.recorte_optimo(b, "laplace")[0]) for b in (2, 3, 4)]
    a.plot([2, 3, 4], rec, "D", ms=3.5, color="k", label="pesos con recorte óptimo")
    a.set_xticks(bits)
    a.set_ylim(30, 105)
    a.set_xlabel("bits")
    a.set_ylabel("aciertos en la prueba (%)")
    a.legend(loc="lower right")
    guardar(fig, "exactitud")


if __name__ == "__main__":
    for n in sys.argv[1:] or FIG:
        FIG[n]()
