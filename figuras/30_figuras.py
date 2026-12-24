"""Figuras grandes del capítulo 30: arquitecturas, espectro del PDM, jitter, ecualizador y ponderación A
cuantificados, y los diagramas de tiempos de las trazas del banco (evidencia/trazas/30a-i2s-trama.json,
30b-pdm-arranque.json y 30c-sonometro-ventana.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/25-<nombre>.png.
Uso: python figuras/30_figuras.py [nombre ...]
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

from calculos import cap30 as C  # noqa: E402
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
    fig.savefig(PNG / f"30-{nombre}.png", dpi=300)
    plt.close(fig)


def log_hz(a):
    a.set_xscale("log")
    a.xaxis.set_major_formatter(plt.FuncFormatter(
        lambda v, _: coma(v / 1e6) + " M" if v >= 1e6 else (coma(v / 1000) + " k" if v >= 1000 else coma(v))))


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- diagramas de bloques
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 12.6)
    a.set_ylim(0, 6.2)
    a.axis("off")
    a.add_patch(plt.Rectangle((3.15, 0.55), 6.4, 5.3, fc="none", ec="k", lw=0.6, ls="--"))
    a.text(6.35, 5.55, "FPGA (un solo reloj clk)", ha="center", fontsize=7)
    caja(a, 0.05, 3.9, 1.85, 1.0, "INMP441\nmicrófono I2S", gris="0.9", fs=7)
    caja(a, 0.05, 1.4, 1.85, 1.0, "MP34DT05\nmicrófono PDM", gris="0.9", fs=7)
    caja(a, 3.35, 3.8, 1.9, 1.2, "30a-i2s\nreceptor\n(maestro)")
    caja(a, 3.35, 1.3, 1.9, 1.2, "30b-pdm\nreloj + CIC\nde 29a, ÷ 64")
    flecha(a, 3.35, 4.6, 1.8, 4.6, "bclk, lrck", dy=0.1)
    flecha(a, 1.8, 4.2, 3.35, 4.2, "sd", dy=-0.3)
    flecha(a, 3.35, 2.1, 1.8, 2.1, "pdm_clk", dy=0.1)
    flecha(a, 1.8, 1.7, 3.35, 1.7, "pdm_dat", dy=-0.3)
    caja(a, 5.75, 2.55, 1.6, 1.2, "ecualizador\nbiquads\n(27a)")
    flecha(a, 5.25, 4.4, 5.75, 3.4)
    flecha(a, 5.25, 1.9, 5.75, 2.9)
    caja(a, 7.8, 3.8, 1.55, 1.2, "30a-i2s\ntransmisor")
    caja(a, 7.8, 1.3, 1.55, 1.2, "30c\nsonómetro")
    flecha(a, 7.35, 3.4, 7.8, 4.4)
    flecha(a, 7.35, 2.9, 7.8, 1.9)
    caja(a, 10.8, 3.9, 1.7, 1.0, "PCM5102A\nDAC (PLL)", gris="0.9")
    caja(a, 10.8, 1.4, 1.7, 1.0, "LED, UART\no pantalla", gris="0.9")
    flecha(a, 9.35, 4.4, 10.8, 4.4, "I2S, 3 hilos", dy=0.12)
    flecha(a, 9.35, 1.9, 10.8, 1.9, "dBFS", dy=0.12)
    a.text(6.3, 0.15, "48 kHz, muestras de 16 a 24 bits; todo lo que va entre bloques lleva una señal de validez",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def arquitectura_sonometro():
    fig, a = plt.subplots(figsize=(5.4, 2.2))
    a.set_xlim(0, 12.4)
    a.set_ylim(0.2, 4.6)
    a.axis("off")
    a.text(0.0, 3.0, "x", va="center")
    flecha(a, 0.3, 3.0, 0.6, 3.0)
    caja(a, 0.6, 2.4, 1.4, 1.2, "x · x\n(DSP)")
    registro(a, 2.1, 2.4, 1.2)
    flecha(a, 2.28, 3.0, 2.6, 3.0)
    caja(a, 2.6, 2.4, 1.9, 1.2, f"Σ de 2ᴷ\n{C.SON.K}+32 = {2 * C.SON.W + C.SON.K} bits")
    registro(a, 4.6, 2.4, 1.2)
    flecha(a, 4.78, 3.0, 5.1, 3.0, "S")
    caja(a, 5.1, 2.4, 1.9, 1.2, "uno más alto e\ny T bits m")
    registro(a, 7.1, 2.4, 1.2)
    flecha(a, 7.28, 3.0, 7.6, 3.0)
    caja(a, 7.6, 2.4, 1.9, 1.2, "e·2ᶠ + tabla[m]\n− (K+2W−3)·2ᶠ", gris="0.9")
    registro(a, 9.6, 2.4, 1.2)
    flecha(a, 9.78, 3.0, 10.1, 3.0)
    caja(a, 10.1, 2.4, 1.5, 1.2, f"× {C.SON.C}\n≫ 16 (DSP)")
    registro(a, 11.7, 2.4, 1.2)
    a.text(11.8, 2.15, "nivel", ha="center", fontsize=7)
    for x, tx in ((1.3, "etapa 1"), (3.55, "etapa 2"), (6.05, "etapa 3"), (8.55, "etapa 4"), (10.85, "etapa 5")):
        a.text(x, 4.0, tx, ha="center", fontsize=7)
    a.text(6.2, 1.45, "gris oscuro = registro; la tabla de 2ᵀ = 64 palabras de 8 bits es una ROM en LUT",
           ha="center", fontsize=7)
    a.text(6.2, 0.95, "la división por 2ᴷ y el fondo de escala son una resta en el dominio del log₂",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-sonometro", comas=False)


# ---------------------------------------------------------------- espectro del PDM y del CIC
@figura
def espectro_pdm():
    bits, y = C.pdm_tono(n_pcm=2048)
    xb = 2.0 * np.array(bits[3 * 64:3 * 64 + 2048 * 64], dtype=float) - 1
    w = np.blackman(len(xb))
    Xb = np.abs(np.fft.rfft(xb * w)) / (w.sum() / 2)
    fb = np.fft.rfftfreq(len(xb), 1 / 3.072e6)
    wy = np.blackman(len(y))
    Y = np.abs(np.fft.rfft((y - y.mean()) * wy)) / (wy.sum() / 2) / 32768
    fy = np.fft.rfftfreq(len(y), 1 / 48000)
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.4))
    a.semilogx(fb[1:], 20 * np.log10(Xb[1:] + 1e-12), color="k", lw=0.3)
    f = np.geomspace(2e3, 1.5e6, 50)
    ntf = 20 * np.log10((2 * np.sin(np.pi * f / 3.072e6)) ** 2) - 47
    a.semilogx(f, ntf, "--", color=G1, lw=0.8, label="pendiente de (1 − z⁻¹)²: 40 dB por década")
    a.axvspan(20, 20e3, color="0.9")
    a.set_ylim(-160, 5)
    a.set_xlim(100, 1.536e6)
    log_hz(a)
    a.set_ylabel("dB (tren PDM)")
    a.legend(loc="lower right", fontsize=7)
    a.set_title("tren PDM de 1 bit a 3,072 MHz (modulador de 2.º orden del modelo)", fontsize=7)
    b.plot(fy / 1e3, 20 * np.log10(Y + 1e-12), color="k", lw=0.5)
    b.axvspan(0, 20, color="0.9")
    b.set_ylim(-160, 5)
    b.set_xlim(0, 24)
    b.set_xlabel("frecuencia (kHz)")
    b.set_ylabel("dBFS (PCM)")
    b.set_title("salida PCM de 30b a 48 kHz (CIC de 4 etapas, R = 64)", fontsize=7)
    guardar(fig, "espectro-pdm")


# ---------------------------------------------------------------- jitter
@figura
def jitter():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    f = np.geomspace(20, 20000, 100)
    for fclk, est in ((50e6, ":"), (27e6, "-"), (100e6, "--"), (400e6, "-.")):
        s = 1 / fclk / math.sqrt(12)
        a.semilogx(f, C.snr_jitter(f, s), est, color="k", label=f"{coma(fclk / 1e6)} MHz: σ = {coma(round(s * 1e9, 2))} ns")
        fm = np.array([50, 500, 5000, 20000]) * 1.0123
        a.semilogx(fm, [C.snr_jitter_medida(v, fclk, n=1 << 13) for v in fm], "o", ms=3, mfc="white", color="k")
    for b_ in (16, 20, 24):
        v = 6.02 * b_ + 1.76
        a.axhline(v, color=G2, lw=0.6)
        a.text(16000, v + 1.5, f"{b_} bits", fontsize=7, color=G1, ha="right")
    log_hz(a)
    a.set_ylim(50, 160)
    a.set_xlabel("frecuencia de la señal (Hz)")
    a.set_ylabel("SNR por jitter (dB)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "jitter")


# ---------------------------------------------------------------- ecualizador y ponderación cuantificados
@figura
def ecualizador_q():
    f = np.geomspace(20, 20000, 1500)
    eq = C.ecualizador()
    eqq = C.cuantifica_sos(eq)
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.2), sharex=True)
    a.semilogx(f, C.sos_db(eq, f), color=G2, lw=2.2, label="coeficientes reales")
    a.semilogx(f, C.sos_db(eqq, f), color="k", lw=0.8, label="coeficientes de 18 bits (27a)")
    a.plot(C.BANDAS, C.GANANCIAS, "o", ms=3, mfc="white", color="k", label="ganancia pedida")
    a.set_ylabel("ganancia (dB)")
    a.legend(loc="lower center", bbox_to_anchor=(0.5, 1.0), fontsize=7, ncol=3)
    b.semilogx(f, C.sos_db(eqq, f) - C.sos_db(eq, f), color="k")
    sos = C.ponderacion_a_digital()
    b.semilogx(f, C.sos_db(C.cuantifica_sos(sos), f) - C.sos_db(sos, f), "--", color=G1)
    b.text(22, 0.35, "ecualizador", fontsize=7)
    b.text(22, -1.2, "ponderación A", fontsize=7, color=G1)
    b.set_ylabel("error (dB)")
    b.set_xlabel("frecuencia (Hz)")
    log_hz(b)
    guardar(fig, "ecualizador-q")


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_i2s():
    ondas.dibujar("30a-i2s-trama", PNG / "30-ondas-i2s.png",
                  [("clk", "reloj"), ("bclk", "bit"), ("lrck", "bit"), ("sd_out", "bit")],
                  desde=248, hasta=300, ancho_in=5.3)


@figura
def ondas_pdm():
    ondas.dibujar("30b-pdm-arranque", PNG / "30-ondas-pdm.png",
                  [("clk", "reloj"), ("pdm_clk", "bit"), ("pdm_dat", "bit"), ("x_val", "bit"), ("x", "bus"),
                   ("y_val", "bit"), ("y", "bus")], desde=488, hasta=524, ancho_in=5.3, formato="d")


@figura
def ondas_sonometro():
    ondas.dibujar("30c-sonometro-ventana", PNG / "30-ondas-sonometro.png",
                  [("clk", "reloj"), ("x_val", "bit"), ("v2", "bit"), ("suma", "bus"), ("v3", "bit"),
                   ("e", "bus"), ("m", "bus"), ("v4", "bit"), ("lr", "bus"), ("nivel_val", "bit"),
                   ("nivel", "bus")], desde=4093, hasta=4106, ancho_in=5.3, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
