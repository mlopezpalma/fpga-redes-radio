"""Figuras grandes del capítulo 26: ventanas, Kaiser, equirrizado, cuantificación de coeficientes, las tres
formas del FIR, la arquitectura de 26a, la respuesta medida en el modelo bit a bit y el diagrama de tiempos de
la traza del banco (evidencia/trazas/26a-fir-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/21-<nombre>.png.
Uso: python figuras/26_figuras.py [nombre ...]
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
from scipy import signal  # noqa: E402

from calculos import cap26 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.72"
N = C.FIR.N
HF = C.remez(N)
ESTILOS = [("k", "-"), (G1, "-"), ("k", ":"), (G2, "-")]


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
    fig.savefig(PNG / f"26-{nombre}.png", dpi=300)
    plt.close(fig)


def db(Hf):
    return 20 * np.log10(np.maximum(np.abs(Hf), 1e-9))


def bandas(a):
    a.axvspan(C.FP, C.FS, color="0.94", zorder=0)


# ---------------------------------------------------------------- respuestas
@figura
def ventanas():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    fc = (C.FP + C.FS) / 2
    for (nombre, win), (col, ls) in zip((("rectangular", "boxcar"), ("Hamming", "hamming"),
                                         ("Blackman", "blackman"), ("Kaiser, β = 8", ("kaiser", 8.0))), ESTILOS):
        h = signal.firwin(N, fc, window=win, fs=1)
        w, Hf = C.respuesta(h)
        a.plot(w, db(Hf), color=col, ls=ls, lw=0.8, label=nombre)
    bandas(a)
    a.set_ylim(-120, 5)
    a.set_xlim(0, 0.5)
    a.set_xlabel("f / fs")
    a.set_ylabel("|H| (dB)")
    a.legend(loc="upper right")
    guardar(fig, "ventanas")


@figura
def kaiser_beta():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1, 1.6]})
    k = np.arange(N)
    for beta, (col, ls) in zip((0, 4, 8, 12), ESTILOS):
        a.plot(k, signal.windows.kaiser(N, beta), color=col, ls=ls, label=f"β = {beta}")
        w, Hf = C.respuesta(C.kaiser_fir(N, beta))
        b.plot(w, db(Hf), color=col, ls=ls, lw=0.8, label=f"β = {beta}")
    a.set_xlabel("k")
    a.set_ylabel("w[k]")
    a.legend(loc="lower center", fontsize=7)
    bandas(b)
    b.set_ylim(-130, 5)
    b.set_xlabel("f / fs")
    b.set_ylabel("|H| (dB)")
    guardar(fig, "kaiser-beta")


@figura
def remez_ventana():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    beta = C.kaiser_beta(80)
    nk = int(C.cifras()["k_n"])
    for h, (col, ls), et in ((HF, ("k", "-"), f"Parks-McClellan, N = {N}"),
                             (C.kaiser_fir(nk, beta), (G1, "-"), f"Kaiser, N = {nk}"),
                             (C.kaiser_fir(N, beta), ("k", ":"), f"Kaiser, N = {N}")):
        w, Hf = C.respuesta(h)
        a.plot(w, db(Hf), color=col, ls=ls, lw=0.8, label=et)
    bandas(a)
    a.axhline(-80, color=G2, lw=0.5, ls="--")
    a.set_ylim(-130, 5)
    a.set_xlim(0, 0.5)
    a.set_xlabel("f / fs")
    a.set_ylabel("|H| (dB)")
    a.legend(loc="upper right")
    guardar(fig, "remez-ventana")


@figura
def cuantificacion():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    w, Hf = C.respuesta(HF)
    a.plot(w, db(Hf), color=G2, lw=1.4, label="coma flotante")
    for b, (col, ls) in zip((10, 12, 14, 18), [("k", ":"), (G1, "-"), ("k", "--"), ("k", "-")]):
        w, Hq = C.respuesta(C.cuantifica(HF, b))
        a.plot(w[w >= 0.15], db(Hq)[w >= 0.15], color=col, ls=ls, lw=0.7, label=f"B = {b}")
        a.axhline(C.suelo_rms_db(N, b), xmin=0.92, xmax=1, color=col, lw=1.2)
    a.set_ylim(-125, 5)
    a.set_xlim(0, 0.5)
    a.set_xlabel("f / fs (rayas a la derecha: suelo eficaz de la ecuación)")
    a.set_ylabel("|H| (dB)")
    a.legend(loc="upper right", ncol=2)
    guardar(fig, "cuantificacion")


@figura
def medida():
    """Respuesta medida con tonos en el modelo bit a bit de 26a, que es el RTL según el banco."""
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    w, Hq = C.respuesta(C.H)
    a.plot(w, db(Hq), color=G2, lw=1.2, label="|H| de los coeficientes Q1.17")
    amp, n = 30000, 700
    fs_, med = np.linspace(0.01, 0.49, 49), []
    t = np.arange(n)
    for f in fs_:
        xs = [round(amp * math.sin(2 * math.pi * f * k)) for k in t]
        ys = np.array(C.FIR.fir(xs), dtype=float)[100:]
        tt = t[100:]
        base = np.column_stack([np.sin(2 * np.pi * f * tt), np.cos(2 * np.pi * f * tt)])
        coef = np.linalg.lstsq(base, ys, rcond=None)[0]
        med.append(20 * np.log10(max(np.hypot(*coef), 1e-3) / amp))
    a.plot(fs_, med, "o", ms=2.5, mfc="white", mec="k", label="medida con tonos en el modelo")
    a.axhline(20 * np.log10(1 / amp), color="k", ls=":", lw=0.6)
    a.text(0.02, 20 * np.log10(1 / amp) - 8, "1 LSB de salida", fontsize=7)
    a.set_ylim(-130, 8)
    a.set_xlim(0, 0.5)
    a.set_xlabel("f / fs")
    a.set_ylabel("ganancia (dB)")
    a.legend(loc="upper right")
    guardar(fig, "medida")


# ---------------------------------------------------------------- diagramas de bloques
def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.06",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def reg(a, x, y, w=0.3, h=0.3):
    a.add_patch(plt.Rectangle((x - w / 2, y - h / 2), w, h, fc="0.6", ec="k", lw=0.6))


def mul(a, x, y, texto):
    a.add_patch(plt.Circle((x, y), 0.2, fc="white", ec="k", lw=0.7))
    a.text(x, y, "×", ha="center", va="center", fontsize=8)
    a.text(x - 0.3, y, texto, ha="right", va="center", fontsize=7)


def suma(a, x, y):
    a.add_patch(plt.Circle((x, y), 0.18, fc="white", ec="k", lw=0.7))
    a.text(x, y, "+", ha="center", va="center", fontsize=8)


def linea(a, xs, ys, flecha=False):
    if flecha:
        a.annotate("", (xs[-1], ys[-1]), (xs[-2], ys[-2]), arrowprops={"arrowstyle": "->", "lw": 0.6})
        xs, ys = xs[:-1], ys[:-1]
    a.plot(xs, ys, color="k", lw=0.6)


@figura
def formas():
    fig, ejes = plt.subplots(3, 1, figsize=(5.4, 5.0))
    titulos = ["Directa: línea de retardo de x y suma de los productos",
               "Transpuesta: x llega a todos; las sumas parciales bajan por los registros",
               "Sistólica: x baja por dos registros por toma; la suma, por uno"]
    for a, tit in zip(ejes, titulos):
        a.set_xlim(-0.6, 9.6)
        a.set_ylim(-0.3, 2.6)
        a.axis("off")
        a.set_title(tit, fontsize=7.5, loc="left")
    xs = [1.5, 3.5, 5.5, 7.5]
    # directa
    a = ejes[0]
    a.text(-0.5, 2.1, "x[n]", va="center")
    linea(a, [0.1, 7.5], [2.1, 2.1])
    for i, x in enumerate(xs):
        if i:
            reg(a, x - 1, 2.1)
        linea(a, [x, x, x], [2.1, 1.45, 1.25], True)
        mul(a, x, 1.05, f"$h_{i}$")
        if i == 0:
            linea(a, [x, x], [0.85, 0.15])
        else:
            linea(a, [x, x, x], [0.85, 0.45, 0.3], True)
        if i:
            suma(a, x, 0.15)
            linea(a, [x - 2 + (0 if i == 1 else 0.18), x - 0.18], [0.15, 0.15], True)
    linea(a, [7.68, 9.0], [0.15, 0.15], True)
    a.text(9.1, 0.15, "y[n]", va="center")
    a.text(4.5, -0.25, "camino: ×, y luego N − 1 sumadores seguidos", ha="center", fontsize=7, color=G1)
    # transpuesta
    a = ejes[1]
    a.text(-0.5, 2.1, "x[n]", va="center")
    linea(a, [0.1, 7.5], [2.1, 2.1])
    for i, x in enumerate(xs):
        linea(a, [x, x, x], [2.1, 1.45, 1.25], True)
        mul(a, x, 1.05, f"$h_{i}$")
        linea(a, [x, x, x], [0.85, 0.45, 0.33], True)
        suma(a, x, 0.15)
        if i < 3:
            reg(a, x + 1, 0.15)
            linea(a, [x + 2 - 0.18, x + 1.15], [0.15, 0.15], True)
            linea(a, [x + 0.85, x + 0.18], [0.15, 0.15], True)
            a.text(x + 1, 0.45, f"$s_{i + 1}$", ha="center", fontsize=7)
    linea(a, [1.5, 1.5, 0.6], [-0.03, -0.2, -0.2])
    a.text(0.5, -0.2, "y[n] = $s_0$", ha="right", va="center", fontsize=7)
    a.text(8.4, 1.0, "camino:\n× y un +", ha="center", fontsize=7, color=G1)
    # sistólica
    a = ejes[2]
    a.text(-0.5, 2.1, "x[n]", va="center")
    linea(a, [0.1, 7.5], [2.1, 2.1])
    for i, x in enumerate(xs):
        if i:
            reg(a, x - 1.3, 2.1)
            reg(a, x - 0.7, 2.1)
        linea(a, [x, x, x], [2.1, 1.45, 1.25], True)
        mul(a, x, 1.05, f"$h_{i}$")
        linea(a, [x, x, x], [0.85, 0.45, 0.33], True)
        suma(a, x, 0.15)
        reg(a, x + 0.6, 0.15)
        linea(a, [x + 0.18, x + 0.45], [0.15, 0.15])
        if i < 3:
            linea(a, [x + 0.75, x + 2 - 0.18], [0.15, 0.15], True)
    linea(a, [8.25, 9.0], [0.15, 0.15], True)
    a.text(9.1, 0.15, "y", va="center")
    a.text(4.5, -0.25, "camino: × y un +; sin difusión de x; latencia ≈ N", ha="center", fontsize=7, color=G1)
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "26-formas.png", dpi=300)
    plt.close(fig)


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(-0.8, 11.2)
    a.set_ylim(-1.5, 4.0)
    a.axis("off")
    a.text(-0.7, 3.5, "x", va="center")
    linea(a, [-0.45, 0.05], [3.5, 3.5], True)
    reg(a, 0.2, 3.5)
    a.text(0.2, 3.85, "etapa 1: xr", ha="center", fontsize=7)
    linea(a, [0.35, 6.5], [3.5, 3.5])
    xs = [1.5, 3.5, 6.5]
    for j, (x, nm) in enumerate(zip(xs, ["0", "1", "M-1"])):
        linea(a, [x, x, x], [3.5, 2.95, 2.8], True)
        mul(a, x, 2.6, f"$c_{{{nm}}}$")
        linea(a, [x, x], [2.4, 2.15])
        reg(a, x, 2.0)
        a.text(x + 0.25, 1.65, f"$p_{{{nm}}}$", fontsize=7)
    a.text(5.0, 2.6, "…", fontsize=10, ha="center", va="center")
    a.text(7.3, 2.6, "etapa 2: M = ⌈N/2⌉\nproductos (DSP)", fontsize=7, va="center")
    ys = 0.5
    xsum = [1.0, 2.4, 3.8, 5.2, 6.6, 8.0, 9.4]
    etq = ["$s_0$", "$s_1$", "", "$s_{M-1}$", "", "$s_{N-2}$", "$s_{N-1}$"]
    prod = ["$p_0$", "$p_1$", None, "$p_{M-1}$", None, "$p_1$", "$p_0$"]
    for x, et, pr in zip(xsum, etq, prod):
        if pr is None:
            a.text(x, ys, "…", ha="center", va="center", fontsize=10)
            continue
        suma(a, x, ys)
        linea(a, [x, x], [ys + 0.75, ys + 0.18], True)
        a.text(x, ys + 0.85, pr, ha="center", fontsize=7)
        reg(a, x - 0.5, ys)
        linea(a, [x - 0.18, x - 0.35], [ys, ys])
        a.text(x - 0.5, ys - 0.42, et, ha="center", fontsize=7)
    for x in (2.4, 3.8, 5.2, 6.6, 8.0, 9.4):
        linea(a, [x - 0.65, x - 1.4 + 0.18], [ys, ys], True)
    linea(a, [10.2, 9.58], [ys, ys], True)
    a.text(10.25, ys, "0", va="center", fontsize=7)
    a.text(5.2, -0.15, "etapa 3: N sumas parciales de WA bits, avanzan con v2;", ha="center", fontsize=7)
    a.text(5.2, -0.45, "las tomas k y N − 1 − k suman el mismo producto", ha="center", fontsize=7, color=G1)
    linea(a, [0.35, 0.0, 0.0, 0.4], [ys, ys, -1.1, -1.1], True)
    caja(a, 0.4, -1.4, 3.6, 0.6, "etapa 4: redondeo y saturación", gris="0.92", fs=7)
    linea(a, [4.0, 4.6], [-1.1, -1.1], True)
    reg(a, 4.75, -1.1)
    a.text(5.05, -1.1, "y, y_val", va="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas_fir():
    ondas.dibujar("26a-fir-arranque", PNG / "26-ondas.png",
                  [("clk", "reloj"), ("rst", "bit"), ("x_val", "bit"), ("x", "analogica"),
                   ("y_val", "bit"), ("y", "analogica")], desde=0, hasta=45)


if __name__ == "__main__":
    for nombre in sys.argv[1:] or list(FIG):
        FIG[nombre.replace("-", "_")]()
        print("png/21-" + nombre.replace("_", "-") + ".png")
