"""Gráficas pequeñas del capítulo 30: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap30.py (modelos de hdl/30a-i2s, 30b-pdm, 30c-sonometro, 29a-cic y 27a-biquad).
Salida: png/30-g-<nombre>.png.   Uso: python figuras/30_graficas.py [nombre ...]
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

from calculos import cap30 as C  # noqa: E402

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
    fig.savefig(PNG / f"30-g-{nombre}.png", dpi=300)
    plt.close(fig)


def log_hz(a):
    a.set_xscale("log")
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: coma(v / 1000) + " k" if v >= 1000 else coma(v)))


@grafica
def bclk():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.3, 1]})
    fs = np.array([8, 16, 32, 44.1, 48, 96, 192]) * 1e3
    a.loglog(fs / 1e3, C.bclk(fs, 16) / 1e6, "s-", ms=2.5, color=G1, label="ranura de 16 bits (32·fₛ)")
    a.loglog(fs / 1e3, C.bclk(fs, 32) / 1e6, "o-", ms=2.5, color="k", label="ranura de 32 bits (64·fₛ)")
    lo, hi = C.HOJAS["inmp441_sck"]
    a.axhspan(lo / 1e6, hi / 1e6, color="0.9")
    a.text(9, 1.6, "SCK del INMP441", fontsize=7)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.set_xlabel("fₛ (kHz)")
    a.set_ylabel("f_BCLK (MHz)")
    a.legend(loc="upper left", fontsize=7)
    # una trama: lrck y los 64 periodos
    per = np.arange(65)
    lr = [0 if p < 32 else 1 for p in per]
    b.step(per, np.array(lr) * 0.8 + 2, where="post", color="k")
    bits = [b_ for _, b_ in C.I2S.serie([(0x5A5A5A, -0x30000)], 24)] + [0]
    b.step(per, np.array(bits) * 0.8, where="post", color="k", lw=0.7)
    b.text(-2, 2.35, "lrck", ha="right", va="center")
    b.text(-2, 0.35, "sd", ha="right", va="center")
    b.annotate("MSB izq.", (1.5, 0.9), (6, 1.45), fontsize=7, arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.annotate("MSB der.", (33.5, 0.9), (38, 1.45), fontsize=7, arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.set_yticks([])
    b.set_xlabel("periodo de bclk en la trama")
    b.set_xlim(-1, 65)
    guardar(fig, "bclk")


@grafica
def jitter():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.geomspace(20, 20000, 100)
    for fclk, est, et in ((27e6, "-", "27 MHz"), (100e6, "--", "100 MHz")):
        s = 1 / fclk / math.sqrt(12)
        a.semilogx(f, C.snr_jitter(f, s), est, color="k", label=f"teoría, reloj de {et}")
        fm = np.array([100, 1000, 5000, 20000]) * 1.0123
        a.semilogx(fm, [C.snr_jitter_medida(v, fclk, n=1 << 13) for v in fm], "o", ms=3, mfc="white", color="k")
    a.axhline(6.02 * 16 + 1.76, color=G2, lw=0.7)
    a.text(25, 6.02 * 16 + 1.76 - 7, "16 bits: " + C.db(6.02 * 16 + 1.76), fontsize=7, color=G1)
    log_hz(a)
    a.set_xlabel("frecuencia de la señal (Hz)")
    a.set_ylabel("SNR por jitter (dB)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "jitter")


@grafica
def sqnr():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    osr = np.geomspace(8, 256, 50)
    for L, est in ((1, ":"), (2, "-"), (3, "--")):
        a.semilogx(osr, [C.sqnr_teorica(L, o) - 6.02 for o in osr], est, color="k", label=f"L = {L}")
    om = [16, 32, 64, 128]
    a.semilogx(om, [C.sqnr_medida(2, o) for o in om], "o", ms=3, mfc="white", color="k",
               label="modelo, L = 2")
    a.axvline(64, color=G2, lw=0.6)
    a.set_xscale("log", base=2)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.set_xlabel("sobremuestreo OSR")
    a.set_ylabel("SNR en banda (dB)")
    a.legend(loc="upper left", fontsize=7, ncol=2)
    guardar(fig, "sqnr")


@grafica
def cic():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    fin = 3.072e6
    f = np.linspace(1, 200e3, 4000)
    a.plot(f / 1e3, C.cic_db(f / fin), color="k")
    for k in (1, 2, 3, 4):
        a.axvspan((48 * k - 20), (48 * k + 20), color="0.9")
    a.axvspan(0, 20, color="0.75")
    a.text(2, -112, "audio", fontsize=7)
    a.text(78, -30, "se pliegan sobre el audio", va="top", fontsize=7)
    a.plot([28], [C.cic_db(28e3 / fin)], "o", ms=3, color="k")
    a.annotate("28 kHz", (28, float(C.cic_db(28e3 / fin))), (60, -15), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_ylim(-120, 5)
    a.set_xlim(0, 200)
    a.set_xlabel("frecuencia a la entrada del CIC (kHz)")
    a.set_ylabel("|H| (dB)")
    guardar(fig, "cic")


@grafica
def dbfs():
    fig, (a, b) = panel(2)
    k = np.arange(64)
    x = np.sin(2 * np.pi * k / 32)
    a.plot(k, x, color=G1, label="x / 2¹⁵")
    a.step(k, x ** 2, where="mid", color="k", label="x²")
    a.axhline(0.5, color="k", ls="--", lw=0.7)
    a.text(34, -0.75, "media de x²: ½ = 0 dBFS", fontsize=7)
    a.set_xlabel("n")
    a.legend(loc="lower left", fontsize=7)
    n = 1 << C.SON.K
    amp = np.geomspace(3, 32767, 14)
    exacto, hw = [], []
    for A in amp:
        xs = [round(A * math.sin(2 * math.pi * j / 64)) for j in range(n)]
        exacto.append(C.SON.dbfs(xs))
        hw.append(C.SON.niveles(xs)[0] / 16)
    b.semilogx(amp, 20 * np.log10(amp / 32768), color=G2, lw=2.5, label="20·log₁₀(A/2¹⁵)")
    b.semilogx(amp, hw, "o", ms=2.5, mfc="white", color="k", label="modelo de 30c")
    b.set_xlabel("amplitud A del seno (LSB)")
    b.set_ylabel("nivel (dBFS)")
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "dbfs")


@grafica
def varianza():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    n = np.array([2 ** k for k in range(6, 15)])
    a.loglog(n, [C.sigma_nivel(v) for v in n], color="k", label="(10/ln 10)·√(2/N)")
    a.loglog(n, [C.sigma_nivel_medida(int(v), ventanas=300) for v in n], "o", ms=3, mfc="white", color="k",
             label="ruido gaussiano, 300 ventanas")
    a.axvline(4096, color=G2, lw=0.6)
    a.text(4400, 0.5, "2¹² (85 ms)", fontsize=7)
    a.set_xscale("log", base=2)
    a.set_yticks([0.05, 0.1, 0.2, 0.5, 1])
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.yaxis.set_minor_formatter(plt.NullFormatter())
    a.set_xlabel("muestras N de la ventana")
    a.set_ylabel("σ del nivel (dB)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "varianza")


@grafica
def log2():
    fig, (a, b) = panel(2)
    u = np.linspace(0, 1, 400)
    a.plot(u, np.log2(1 + u), color=G2, lw=2.5, label="log₂(1 + u)")
    a.plot(u, u, ":", color="k", label="u (sin tabla)")
    t = np.array(C.SON.tabla(3, 8)) / 256
    a.step(np.arange(9) / 8, np.r_[t, t[-1]], where="post", color="k", label="tabla, T = 3")
    a.set_xlabel("u (bits tras el uno más alto)")
    a.legend(loc="upper left", fontsize=7)
    uu, e = C.error_tabla()
    sel = uu < 0.25
    b.plot(uu[sel], e[sel] * 1000, color="k", lw=0.6)
    cota = C.cota_tabla() * 1000
    b.axhline(cota, color=G1, ls="--", lw=0.7)
    b.axhline(-cota, color=G1, ls="--", lw=0.7)
    b.set_xlabel("u")
    b.set_ylabel("error (×10⁻³)")
    guardar(fig, "log2")


@grafica
def ponderacion():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.geomspace(10, 23000, 600)
    a.semilogx(f, C.ponderacion_a(f), color="k", label="A(f), IEC 61672-1")
    sos = C.ponderacion_a_digital()
    a.semilogx(f, C.sos_db(sos, f), "--", color=G1, label="bilineal a 48 kHz")
    for v in (31.5, 100, 1000, 10000):
        a.plot(v, C.ponderacion_a(v), "o", ms=2.5, color="k")
    a.set_ylim(-75, 8)
    log_hz(a)
    a.set_xlabel("frecuencia (Hz)")
    a.set_ylabel("ponderación (dB)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "ponderacion")


@grafica
def ecualizador():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.geomspace(20, 20000, 800)
    eq = C.ecualizador()
    for s in eq:
        a.semilogx(f, C.sos_db(s[None, :], f), color=G2, lw=0.6)
    a.semilogx(f, C.sos_db(eq, f), color="k", lw=1.1, label="suma de las 10 bandas")
    a.plot(C.BANDAS, C.GANANCIAS, "o", ms=2.5, mfc="white", color="k", label="ganancia pedida")
    log_hz(a)
    a.set_xlabel("frecuencia (Hz)")
    a.set_ylabel("ganancia (dB)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "ecualizador")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
        print("ok", nombre)
