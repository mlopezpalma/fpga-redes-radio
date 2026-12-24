"""Figuras grandes del capítulo 29: arquitecturas, respuesta del CIC, poda de Hogenauer, cadena CIC +
compensador medida en los modelos bit a bit y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/29a-cic-arranque.json y 29b-polifasico-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/24-<nombre>.png.
Uso: python figuras/29_figuras.py [nombre ...]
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
from matplotlib.ticker import ScalarFormatter  # noqa: E402

from calculos import cap29 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2, G3 = "0.45", "0.75", "0.88"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            for eje, escala in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
                if comas and escala == "linear" and isinstance(eje.get_major_formatter(), ScalarFormatter):
                    eje.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"29-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.18):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_cic():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 13)
    a.set_ylim(0, 5)
    a.axis("off")
    a.text(0.0, 3.0, "x\n(fs)", va="center", fontsize=7)
    x0 = 0.6
    for j in range(2):
        xc = x0 + j * 1.9
        flecha(a, xc, 3.0, xc + 0.3, 3.0)
        caja(a, xc + 0.3, 2.6, 0.8, 0.8, "+", fs=9)
        registro(a, xc + 1.25, 2.6, 0.8)
        flecha(a, xc + 1.1, 3.0, xc + 1.25, 3.0)
        a.plot([xc + 1.43, xc + 1.6, xc + 1.6, xc + 0.7], [3.0, 3.0, 2.2, 2.2], "k", lw=0.7)
        flecha(a, xc + 0.7, 2.2, xc + 0.7, 2.6)
    a.text(4.6, 3.0, "…", fontsize=12, va="center")
    caja(a, 5.15, 2.55, 0.9, 0.9, "↓R", gris=G3, fs=9)
    flecha(a, 4.95, 3.0, 5.15, 3.0)
    x1 = 6.25
    for j in range(2):
        xc = x1 + j * 2.6
        flecha(a, xc - 0.2, 3.0, xc + 1.5, 3.0)
        caja(a, xc + 1.5, 2.6, 0.8, 0.8, "−", fs=9)
        registro(a, xc + 2.35, 2.6, 0.8)
        a.plot([xc + 0.1, xc + 0.1], [3.0, 1.9], "k", lw=0.7)
        caja(a, xc + 0.2, 1.5, 1.0, 0.7, f"z⁻ᴹ", fs=7)
        a.plot([xc + 0.1, xc + 0.2], [1.85, 1.85], "k", lw=0.7)
        a.plot([xc + 1.2, xc + 1.9, xc + 1.9], [1.85, 1.85, 2.6], "k", lw=0.7)
        flecha(a, xc + 1.9, 2.4, xc + 1.9, 2.6)
    a.text(11.6, 3.0, "…", fontsize=12, va="center")
    flecha(a, 11.95, 3.0, 12.3, 3.0)
    a.text(12.35, 3.0, "y\n(fs/R)", va="center", fontsize=7)
    a.text(2.4, 4.3, "N integradores a fs", ha="center", fontsize=7)
    a.text(8.9, 4.3, "N peines a fs/R", ha="center", fontsize=7)
    a.text(5.6, 4.3, "diezmado", ha="center", fontsize=7)
    a.text(6.5, 0.75, "todos los registros de B = B_in + N·⌈log₂(RM)⌉ bits; los integradores dan la vuelta",
           ha="center", fontsize=7)
    a.text(6.5, 0.2, "rectángulo gris = registro; sin multiplicadores: 2N sumadores y N·M registros de retardo",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-cic", comas=False)


@figura
def arquitectura_poli():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 14)
    a.set_ylim(0, 6.2)
    a.axis("off")
    a.text(0.0, 3.4, "x", va="center", fontsize=7)
    flecha(a, 0.25, 3.4, 0.5, 3.4)
    caja(a, 0.5, 2.6, 1.6, 1.6, "registro x\ny fase p\n(contador\nmód. D)", fs=7)
    registro(a, 2.2, 2.6, 1.6)
    filas = [(4.6, "× h[p]", "S0 = A0 + P0"), (3.2, "× h[D+p]", "S1 = A1 + P1"),
             (1.2, "× h[(K−1)D+p]", "S(K−1)")]
    for y, prod, acc in filas:
        flecha(a, 2.38, 3.4, 2.75, y + 0.3)
        caja(a, 2.75, y, 2.15, 0.6, prod, gris=G3, fs=7)
        registro(a, 5.0, y, 0.6)
        flecha(a, 5.18, y + 0.3, 5.5, y + 0.3)
        caja(a, 5.5, y, 2.0, 0.6, acc, fs=7)
        registro(a, 7.6, y, 0.6)
    a.text(3.9, 2.25, "⋮", fontsize=11, ha="center")
    a.text(6.5, 2.25, "⋮", fontsize=11, ha="center")
    caja(a, 8.25, 1.2, 2.4, 0.6, "t(K−1) ← S(K−1)", fs=7)
    caja(a, 8.25, 3.2, 2.4, 0.6, "t1 ← S1 + t2", fs=7)
    caja(a, 10.35, 4.6, 1.8, 0.6, "y ← S0 + t1", fs=7)
    flecha(a, 7.78, 4.9, 10.35, 4.9)
    flecha(a, 7.78, 3.5, 8.25, 3.5)
    flecha(a, 7.78, 1.5, 8.25, 1.5)
    flecha(a, 9.45, 1.8, 9.45, 3.2)
    a.text(9.55, 2.4, "t2 … ", fontsize=7)
    flecha(a, 10.0, 3.8, 10.9, 4.6)
    registro(a, 12.2, 4.6, 0.6)
    caja(a, 12.45, 3.4, 1.5, 0.8, "redondeo\nsaturación", fs=7)
    a.plot([12.38, 13.2, 13.2], [4.9, 4.9, 4.2], "k", lw=0.7)
    flecha(a, 13.2, 3.4, 13.2, 2.9)
    a.text(13.2, 2.6, "y (fs/D)", ha="center", fontsize=7)
    for x, tx in ((1.3, "etapa 1"), (3.9, "etapa 2: DSP"), (6.5, "etapa 3: bloque"), (10.4, "al acabar el bloque")):
        a.text(x, 5.75, tx, ha="center", fontsize=7)
    a.text(7.0, 0.45, "cada ciclo, K = N/D productos; al acabar un bloque de D muestras avanza la cadena t y sale y",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-poli", comas=False)


# ---------------------------------------------------------------- respuesta del CIC y plegado
@figura
def respuesta_cic():
    R = 8
    nu = np.linspace(1e-4, R / 2, 4000)
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    nub = 0.2
    for k in range(1, R // 2 + 1):
        a.axvspan(k - nub, min(k + nub, R / 2), color=G3, lw=0)
    a.axvspan(0, nub, color=G2, lw=0)
    estilos = ["-", "--", "-.", ":", "-"]
    grises = [G2, G1, "0.3", "0.15", "k"]
    for n in range(1, 6):
        a.plot(nu, 20 * np.log10(C.h_cic(nu / R, R, n) + 1e-12), color=grises[n - 1], ls=estilos[n - 1],
               lw=0.8 if n < 5 else 1.0, label=f"N = {n}")
    a.set_xlim(0, R / 2)
    a.set_ylim(-140, 5)
    a.set_xlabel("ν = f·R (ciclos por muestra de SALIDA), R = 8, M = 1")
    a.set_ylabel("|H(ν)|/G (dB)")
    a.text(0.1, -132, "útil", ha="center", fontsize=7)
    a.text(1.25, -132, "← bandas que se pliegan sobre la útil", ha="left", fontsize=7)
    a.legend(loc="upper right", ncol=5)
    guardar(fig, "respuesta-cic")


@figura
def poda():
    wouts = list(range(10, 21))
    med, teo = [], []
    for w in wouts:
        vm, vt = C.var_medida_wout(w)
        med.append(vm)
        teo.append(vt)
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    a.plot(wouts, teo, "k-", label="Hogenauer: Σ F_j²·2^(2B_j)/12 + 1/12")
    a.plot(wouts, med, "ko", ms=3.5, mfc="white", label="medida en el modelo podado (20 000 muestras)")
    a.axhline(1 / 12, color=G1, ls="--", label="solo el truncamiento de salida, 1/12")
    a.axhline(2 / 12, color=G2, ls=":", label="cota de diseño, 2/12")
    a.set_xlabel("bits de salida WOUT (R = 16, N = 4, M = 1, B_in = 16)")
    a.set_ylabel("varianza del error (LSB²)")
    a.set_ylim(0, 0.2)
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "poda")


@figura
def cadena():
    f = np.linspace(1e-4, 0.5, 2000)
    puntos = np.array([0.02, 0.06, 0.1, 0.14, 0.18, 0.2, 0.24, 0.28, 0.32, 0.36, 0.42, 0.48])
    med = [C.tono_por_cadena(v / 16) for v in puntos]
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4), gridspec_kw={"width_ratios": [1.2, 1]})
    for ax in (a, b):
        ax.plot(f, 20 * np.log10(C.h_cic(f / 16)), color=G1, ls="--", label="CIC solo")
        ax.plot(f, 20 * np.log10(C.cadena(f) + 1e-12), "k", label="CIC + compensador")
        ax.plot(puntos, 20 * np.log10(np.array(med) + 1e-12), "ko", ms=3, mfc="white",
                label="tonos por los modelos bit a bit")
        ax.set_xlabel("f (ciclos por muestra de fs/R)")
    a.set_ylim(-100, 5)
    a.set_ylabel("dB")
    a.axvspan(0.3, 0.5, color=G3, lw=0)
    a.legend(loc="center left", fontsize=7)
    b.set_xlim(0, 0.22)
    b.set_ylim(-3, 0.5)
    b.axvspan(0, 0.2, color=G3, lw=0)
    b.set_title("banda de paso, ampliada", fontsize=7)
    guardar(fig, "cadena")


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_cic():
    ondas.dibujar("29a-cic-arranque", PNG / "29-ondas-cic.png",
                  [("rst", "bit"), ("x_val", "bit"), ("x", "analogica"), ("y_val", "bit"), ("y", "analogica")],
                  desde=0, hasta=105, ancho_in=5.4)


@figura
def ondas_poli():
    ondas.dibujar("29b-polifasico-arranque", PNG / "29-ondas-poli.png",
                  [("clk", "reloj"), ("rst", "bit"), ("x_val", "bit"), ("x", "analogica"), ("y_val", "bit"),
                   ("y", "bus")], desde=2, hasta=26, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
