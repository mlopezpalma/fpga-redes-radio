"""Figuras grandes del capítulo 25: plegado, SNR frente al nivel, espectros y SNR del sigma-delta de 25a,
estabilidad, tonos, arquitecturas y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/25a-sigma-delta-arranque.json y 25b-adc-paralelo-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/20-<nombre>.png.
Uso: python figuras/25_figuras.py [nombre ...]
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

from calculos import cap25 as C  # noqa: E402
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
    fig.savefig(PNG / f"25-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- muestreo
@figura
def plegado():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    f = np.linspace(0, 140, 2801)
    for fs, est in ((20, ":"), (40, "--"), (65, "-")):
        a.plot(f, [C.alias(v, fs) for v in f], "k", ls=est, lw=0.8 if fs == 65 else 0.6,
               label=f"$f_s$ = {fs} MS/s")
    for v in (10, 40, 70, 120):
        a.plot(v, C.alias(v, 65), "o", ms=3.5, color="k")
        dx, dy = (5, -3.5) if v == 70 else (2, 2.2)
        a.annotate(f"{v} → {coma(C.alias(v, 65))}", (v, C.alias(v, 65)), xytext=(v + dx, C.alias(v, 65) + dy),
                   fontsize=7)
    a.set_xlabel("frecuencia del tono a la entrada del ADC (MHz)")
    a.set_ylabel("frecuencia aparente $f_a$ (MHz)")
    a.set_xlim(0, 140)
    a.set_ylim(0, 38)
    a.legend(loc="upper right", ncol=3)
    guardar(fig, "plegado")


@figura
def snr_nivel():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    nivel = np.linspace(-60, 6, 45)
    for nb, m in ((8, "o"), (12, "s"), (16, "^")):
        med = [C.snr_cuantificador(nb, amp=10 ** (d / 20)) for d in nivel]
        lin = nivel <= 0
        a.plot(nivel[lin], C.snr_ideal(nb) + nivel[lin], color=G1, lw=0.7)
        a.plot(nivel, med, m, ms=2.6, color="k", mfc="white", label=f"N = {nb}")
    a.axvline(0, color=G2, lw=0.5, ls=":")
    a.text(-9, 3, "recorte →", fontsize=7)
    a.set_xlabel("amplitud del seno respecto del fondo de escala (dB)")
    a.set_ylabel("SNR (dB)")
    a.set_ylim(0, 105)
    a.legend(loc="upper left")
    guardar(fig, "snr-nivel")


# ---------------------------------------------------------------- sigma-delta
@figura
def espectro_sd():
    fig, axs = plt.subplots(2, 1, figsize=(5.2, 3.4), sharex=True)
    n = C.N_SD
    f = np.arange(1, n // 2) / n
    for a, L in zip(axs, (1, 2)):
        y, _ = C.salida_sd(L)
        Y = np.abs(np.fft.rfft(y))[1:n // 2] ** 2
        Y = 10 * np.log10(Y / (n / 2) ** 2 * 2 + 1e-30)
        # media en bandas logarítmicas para que se vea la pendiente
        a.semilogx(f, Y, color=G2, lw=0.3)
        bordes = np.unique(np.logspace(0, math.log10(n // 2 - 1), 120).astype(int))
        cen = [(f[i0 - 1] * f[i1 - 1]) ** 0.5 for i0, i1 in zip(bordes, bordes[1:])]
        med = [10 * np.log10(np.mean(10 ** (Y[i0 - 1:i1 - 1] / 10))) for i0, i1 in zip(bordes, bordes[1:])]
        a.semilogx(cen, med, "k", lw=0.9, label="salida de 25a (media por bandas)")
        teo = 10 * np.log10(2 * (1 / 3) * 2 / n * (2 * np.sin(np.pi * f)) ** (2 * L))
        a.semilogx(f, teo, "k", ls="--", lw=0.7, label="(1/3)·|NTF|² del modelo lineal")
        a.set_ylabel("dB")
        a.set_ylim(-190, 5)
        a.text(1.5e-5, -30, f"L = {L}", fontsize=8)
        a.axvline(C.K_SD / n, color=G1, lw=0.4, ls=":")
    axs[0].legend(loc="lower right", fontsize=7)
    axs[1].set_xlabel("f / $f_s$")
    guardar(fig, "espectro-sd")


@figura
def snr_osr():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    osr = 2 ** np.arange(2, 11)
    for L, m, est in ((1, "o", "-"), (2, "s", "--")):
        a.semilogx(osr, [C.snr_sd_teoria(L, o) for o in osr], "k", ls=est, lw=0.7, base=2,
                   label=f"teoría, L = {L}")
        a.semilogx(osr, [C.snr_sd_medida(L, int(o)) for o in osr], m, ms=3.2, color="k", mfc="white", base=2,
                   label=f"modelo de 25a, L = {L}")
    suelo = [C.snr_ideal(16) - 6.0206 + 10 * math.log10(o) for o in osr]
    a.semilogx(osr, suelo, color=G1, lw=0.7, ls=":", base=2, label="entrada de 16 bits")
    a.set_xlabel("OSR = $f_s$ / 2B")
    a.set_ylabel("SNR en la banda (dB)")
    a.set_ylim(0, 140)
    a.legend(loc="upper left", fontsize=7, ncol=2)
    guardar(fig, "snr-osr")


@figura
def estabilidad():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    x = np.linspace(0, 0.96, 49)
    w = [C.estados_continua(v) for v in x]
    a.semilogy(x, [v[1] for v in w], "s", ms=2.6, color="k", mfc="white", label="|w₂| máximo (orden 2)")
    a.semilogy(x, [v[0] for v in w], "o", ms=2.6, color="k", label="|w₁| máximo (orden 2)")
    a.semilogy(x, [C.estados_continua(v, 1)[0] for v in x], "^", ms=2.6, color=G1, label="|w₁| máximo (orden 1)")
    a.axhline(16, color=G1, lw=0.6, ls="--")
    a.text(0.02, 19, "límite con G = 5: ±16 fondos de escala", fontsize=7)
    a.set_xlabel("entrada continua x / FS")
    a.set_ylabel("estado / FS")
    a.set_ylim(0.5, 100)
    a.legend(loc="center left", fontsize=7)
    guardar(fig, "estabilidad")


@figura
def tonos():
    fig, axs = plt.subplots(1, 2, figsize=(5.2, 2.1), sharey=True)
    for a, dit, tit in ((axs[0], False, "25a, orden 1"), (axs[1], True, "con dither (25-e10)")):
        _, d = C.espectro_tonos(0.25, dither=dit)
        fr = np.arange(len(d)) / 8192
        a.plot(fr[1:], np.maximum(d[1:], -80), color="k", lw=0.4)
        a.set_title(f"x = FS/4: {tit}", fontsize=7)
        a.set_xlabel("f / $f_s$")
        a.set_ylim(-80, 8)
    axs[0].set_ylabel("amplitud (dB)")
    guardar(fig, "tonos")


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_sd():
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.set_xlim(0, 12)
    a.set_ylim(0.0, 4.4)
    a.axis("off")
    a.text(0.0, 3.0, "x (W bits)", va="center", fontsize=7)
    flecha(a, 1.05, 3.0, 1.4, 3.0)
    caja(a, 1.4, 2.6, 1.6, 0.8, "w₁ + x − v", fs=7)
    registro(a, 3.15, 2.6, 0.8)
    flecha(a, 3.0, 3.0, 3.15, 3.0)
    a.text(2.2, 3.6, "integrador 1", ha="center", fontsize=7)
    flecha(a, 3.33, 3.0, 4.2, 3.0)
    a.text(3.5, 3.15, "w₁", fontsize=7)
    caja(a, 4.2, 2.6, 1.7, 0.8, "w₂ + w₁ − 2v", fs=7)
    registro(a, 6.05, 2.6, 0.8)
    flecha(a, 5.9, 3.0, 6.05, 3.0)
    a.text(5.05, 3.6, "integrador 2", ha="center", fontsize=7)
    flecha(a, 6.23, 3.0, 7.1, 3.0)
    a.text(6.4, 3.15, "w₂", fontsize=7)
    caja(a, 7.1, 2.6, 1.6, 0.8, "bit de signo\ny = ~signo", fs=7)
    flecha(a, 8.7, 3.0, 9.6, 3.0)
    a.text(9.65, 3.0, "y → patilla\n→ RC → audio", va="center", fontsize=7)
    caja(a, 3.35, 1.2, 3.4, 0.75, "v = y ? +2ᵂ⁻¹ : −2ᵂ⁻¹\n(multiplexor de constantes)", gris="0.92", fs=7)
    a.plot([9.15, 9.15], [3.0, 1.575], "k", lw=0.7)
    flecha(a, 9.15, 1.575, 6.75, 1.575)
    a.text(7.85, 1.68, "y", fontsize=7)
    a.plot([3.35, 2.2], [1.575, 1.575], "k", lw=0.7)
    flecha(a, 2.2, 1.575, 2.2, 2.6)
    flecha(a, 5.05, 1.95, 5.05, 2.6)
    a.text(6.0, 0.45, "rectángulo gris = registro de W + G bits; sin multiplicadores: dos sumadores de tres "
           "entradas", ha="center", fontsize=7)
    guardar(fig, "arquitectura-sd", comas=False)


@figura
def arquitectura_adc():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 12.4)
    a.set_ylim(0.0, 4.6)
    a.axis("off")
    caja(a, 0.1, 1.6, 1.7, 2.0, "AD9226\n12 bits\nlatencia\n7 ciclos", gris="0.92", fs=7)
    a.plot([2.3, 2.3], [0.9, 4.4], color=G1, lw=0.6, ls="--")
    a.text(2.4, 4.3, "FPGA", fontsize=7)
    caja(a, 2.7, 3.55, 1.9, 0.65, "divisor: clk/DIV", fs=7)
    flecha(a, 2.7, 3.87, 1.8, 3.4)
    a.text(1.95, 3.95, "adc_clk", ha="right", fontsize=7)
    flecha(a, 1.8, 2.6, 2.9, 2.6)
    a.text(1.9, 2.75, "d, otr", fontsize=7)
    registro(a, 2.9, 2.1, 1.0)
    a.text(3.0, 1.95, "IOB: bajada\nde adc_clk", ha="center", va="top", fontsize=7)
    flecha(a, 3.08, 2.6, 4.3, 2.6)
    caja(a, 4.3, 2.2, 1.9, 0.8, "MSB invertido:\ncompl. a dos", fs=7)
    registro(a, 6.35, 2.2, 0.8)
    flecha(a, 6.2, 2.6, 6.35, 2.6)
    flecha(a, 6.53, 2.6, 7.4, 2.6)
    a.text(6.6, 2.75, "muestra", fontsize=7)
    caja(a, 7.4, 2.2, 1.9, 0.8, "acumula 2ᴷ\nmuestras", fs=7)
    registro(a, 9.45, 2.2, 0.8)
    flecha(a, 9.3, 2.6, 9.45, 2.6)
    flecha(a, 9.63, 2.6, 10.3, 2.6)
    a.text(10.35, 2.6, "suma\n(W + K bits)", va="center", fontsize=7)
    caja(a, 4.3, 1.0, 1.9, 0.65, "cuenta OTR", fs=7)
    a.plot([3.9, 3.9], [2.6, 1.33], "k", lw=0.7)
    flecha(a, 3.9, 1.33, 4.3, 1.33)
    a.text(6.2, 0.35, "el dato sale 3,5–7 ns tras la subida de adc_clk y se captura medio periodo después",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-adc", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_sd():
    ondas.dibujar("25a-sigma-delta-arranque", PNG / "25-ondas-sd.png",
                  [("clk", "reloj"), ("x", "bus"), ("w1", "analogica"), ("w2", "analogica"),
                   ("y", "bit")], desde=0, hasta=30, ancho_in=5.2, formato="d")


@figura
def ondas_adc():
    ondas.dibujar("25b-adc-paralelo-arranque", PNG / "25-ondas-adc.png",
                  [("clk", "reloj"), ("adc_clk", "bit"), ("d_adc", "bus"), ("val", "bit"), ("muestra", "bus"),
                   ("val_suma", "bit"), ("suma", "bus")], desde=0, hasta=44, ancho_in=5.4, formato="x")


if __name__ == "__main__":
    nombres = sys.argv[1:] or list(FIG)
    for n in nombres:
        FIG[n.replace("-", "_")]()
        print("png/20-" + n.replace("_", "-") + ".png")
