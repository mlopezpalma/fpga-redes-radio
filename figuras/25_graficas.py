"""Gráficas pequeñas del capítulo 25: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap25.py, que importa los modelos de hdl/25a-sigma-delta y hdl/25b-adc-paralelo.
Salida: png/25-g-<nombre>.png.   Uso: python figuras/25_graficas.py [nombre ...]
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

from calculos import cap25 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2, G3 = "0.45", "0.7", "0.88"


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
    fig.savefig(PNG / f"25-g-{nombre}.png", dpi=300)
    plt.close(fig)


def triangulo(f, centro, b):
    return np.clip(1 - np.abs(f - centro) / b, 0, None)


# ---------------------------------------------------------------- muestreo
@grafica
def replicas():
    fig, axs = panel(2, sharey=True)
    f = np.linspace(-3.2, 3.2, 2000)
    for a, fs, tit in ((axs[0], 3.0, "$f_s$ = 3B: sin solape"), (axs[1], 1.5, "$f_s$ = 1,5B: aliasing")):
        tot = np.zeros_like(f)
        for k in range(-3, 4):
            r = triangulo(f, k * fs, 1.0)
            tot += r
            a.plot(f, r, color="k" if k == 0 else G1, lw=0.9 if k == 0 else 0.6, ls="-" if k == 0 else "--")
        if fs < 2:
            sol = np.minimum(triangulo(f, 0, 1), triangulo(f, fs, 1)) + np.minimum(triangulo(f, 0, 1),
                                                                                   triangulo(f, -fs, 1))
            a.fill_between(f, 0, sol, color=G2, lw=0)
        a.axvline(fs / 2, color=G1, lw=0.5, ls=":")
        a.axvline(-fs / 2, color=G1, lw=0.5, ls=":")
        a.set_title(tit, fontsize=7)
        a.set_xlabel("f / B")
        a.set_xlim(-3.2, 3.2)
        a.set_ylim(0, 1.25)
    axs[0].set_ylabel("$T\\,|X_s(f)|$")
    guardar(fig, "replicas")


@grafica
def alias():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.3]})
    fs = 10
    f = np.linspace(0, 25, 1001)
    a.plot(f, [C.alias(v, fs) for v in f], "k")
    for v in (3, 7, 13, 17):
        a.plot(v, C.alias(v, fs), "o", ms=3, color="k" if v == 3 else G1)
    a.axhline(fs / 2, color=G2, lw=0.5, ls=":")
    a.set_xlabel("f (MHz) con $f_s$ = 10 MHz")
    a.set_ylabel("$f_a$ (MHz)")
    t = np.linspace(0, 1.0, 2000)
    b.plot(t, np.cos(2 * np.pi * 7 * t), color=G1, lw=0.6, label="7 MHz")
    b.plot(t, np.cos(2 * np.pi * 3 * t), "k", lw=0.9, label="3 MHz")
    n = np.arange(0, 11) / fs
    b.plot(n, np.cos(2 * np.pi * 7 * n), "o", ms=3.5, mfc="white", mec="k")
    b.set_xlabel("t (µs)")
    b.set_ylim(-1.2, 1.7)
    b.legend(loc="upper center", ncol=2)
    guardar(fig, "alias")


@grafica
def sinc():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    n = np.arange(0, 9)
    x = np.array([0.1, 0.6, 0.9, 0.4, -0.3, -0.8, -0.5, 0.2, 0.5])
    t = np.linspace(-1, 9, 2000)
    tot = np.zeros_like(t)
    for k, v in zip(n, x):
        s = v * np.sinc(t - k)
        tot += s
        a.plot(t, s, color=G2, lw=0.5)
    a.plot(t, tot, "k", lw=1.0)
    a.plot(n, x, "o", ms=3.5, color="k")
    a.axhline(0, color=G1, lw=0.4)
    a.set_xlabel("t / T")
    a.set_ylabel("x(t)")
    a.set_xlim(-1, 9)
    guardar(fig, "sinc")


@grafica
def pasobanda():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    r = np.linspace(1, 6.2, 700)       # f_H / B
    y = np.linspace(0.01, 13, 700)     # f_s / B
    R, Y = np.meshgrid(r, y)
    ok = Y >= 2 * R
    for k in range(2, 8):
        ok |= (Y >= 2 * R / k) & (Y <= 2 * (R - 1) / (k - 1))
    a.contourf(R, Y, ok, levels=[-0.5, 0.5, 1.5], colors=[G2, "white"])
    a.contour(R, Y, ok, levels=[0.5], colors="k", linewidths=0.5)
    rf = 108 / 20
    for k, lo, hi in C.zonas_pasobanda(88, 108)[1:]:
        a.plot([rf, rf], [lo / 20, hi / 20], color="k", lw=2.2)
    a.annotate("FM 88–108 MHz", (rf, 4.0), xytext=(3.6, 9.0), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.text(1.3, 10.5, "$f_s \\geq 2f_H$", fontsize=7)
    a.text(4.0, 0.5, "gris: aliasing", fontsize=7)
    a.set_xlim(1, 6.2)
    a.set_ylim(0, 13)
    a.set_xlabel("$f_H / B$")
    a.set_ylabel("$f_s / B$")
    guardar(fig, "pasobanda")


@grafica
def zoh():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.4]})
    t = np.linspace(0, 1, 500)
    a.plot(t, np.sin(2 * np.pi * t), color=G1, lw=0.6)
    n = np.arange(0, 9) / 8
    a.step(n, np.sin(2 * np.pi * n), where="post", color="k")
    a.fill_between([n[1], n[2]], 0, np.sin(2 * np.pi * n[1]), color=G2, lw=0)
    a.set_xlabel("t / periodo")
    a.set_ylabel("salida del DAC")
    f = np.linspace(0.001, 3, 1500)
    b.plot(f, 20 * np.log10(np.abs(np.sinc(f)) + 1e-9), "k")
    for k in (0, 1, 2):
        for s in (+1, -1):
            fi = k + s * 0.1
            if fi > 0:
                b.plot(fi, C.zoh_db(fi), "v" if k else "o", ms=3, color="k" if k == 0 else G1)
    b.axvline(0.5, color=G2, lw=0.5, ls=":")
    b.set_ylim(-40, 3)
    b.set_xlabel("f / $f_s$")
    b.set_ylabel("|H| (dB)")
    guardar(fig, "zoh")


@grafica
def jitter():
    fig, (a, b) = panel(2)
    t = np.linspace(0, 1, 500)
    a.plot(t, np.sin(2 * np.pi * t), "k")
    t0, dt = 0.5, 0.06
    pend = 2 * np.pi * np.cos(2 * np.pi * t0)
    a.plot([t0 - 0.15, t0 + 0.15], [pend * -0.15, pend * 0.15], color=G1, lw=0.6)
    a.fill_between([t0, t0 + dt], [0, 0], [0, pend * dt], color=G2, lw=0)
    a.annotate("δt", (t0 + dt / 2, 0.15), ha="center")
    a.annotate("e ≈ x′·δt", (t0 + dt, pend * dt), xytext=(0.66, -0.9), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("t / periodo")
    f = np.logspace(5, 9, 200)
    for s, est in ((1e-12, "-"), (10e-12, "--"), (50e-12, ":")):
        b.semilogx(f, [C.snr_jitter(v, s) for v in f], "k", ls=est, label=f"{coma(s * 1e12)} ps")
    b.axhline(C.snr_ideal(12), color=G1, lw=0.6)
    b.text(1.3e5, C.snr_ideal(12) + 2, "12 bits", fontsize=7, color=G1)
    b.set_xlabel("$f_{in}$ (Hz)")
    b.set_ylabel("$\\mathrm{SNR}_j$ (dB)")
    b.set_ylim(20, 130)
    b.legend(loc="upper right")
    guardar(fig, "jitter")


@grafica
def snr():
    fig, (a, b) = panel(2)
    n = 3
    t = np.linspace(0, 1, 400)
    v = np.sin(2 * np.pi * t) * (1 - 2.0 ** -n)
    c, _ = C.ADC.cuantifica(v, n)
    rec = (c + 0.5) / (1 << (n - 1)) - 1
    a.plot(t, v, color=G1, lw=0.6)
    a.plot(t, rec, "k", lw=0.8)
    a.plot(t, 4 * (rec - v) - 1.9, color="k", lw=0.5)
    a.text(0.02, -1.45, "error × 4", fontsize=7)
    a.set_xlabel("t / periodo")
    a.set_yticks([])
    bits = np.arange(1, 17)
    b.plot(bits, C.snr_ideal(bits), color=G1, lw=0.7, label="6,02N + 1,76")
    b.plot(bits, [C.snr_cuantificador(int(k)) for k in bits], "o", ms=2.5, color="k", label="modelo de 25b")
    b.set_xlabel("N (bits)")
    b.set_ylabel("SNR (dB)")
    b.legend(loc="upper left")
    guardar(fig, "snr")


@grafica
def enob():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.logspace(5, 8.5, 200)
    for s, est in ((0.5e-12, "-"), (1.5e-12, "--"), (5e-12, ":")):
        tot = [C.suma_db(C.snr_ideal(12), C.snr_jitter(v, s)) for v in f]
        a.semilogx(f, [(x - 1.7609) / 6.0206 for x in tot], "k", ls=est, label=f"σ = {coma(s * 1e12)} ps")
    a.plot(10e6, C.AD9226["enob_10mhz"], "s", ms=3.5, color="k")
    a.annotate("AD9226", (10e6, C.AD9226["enob_10mhz"]), xytext=(1.5e6, 9.0),
               arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("$f_{in}$ (Hz)")
    a.set_ylabel("ENOB (bits)")
    a.set_ylim(7, 12.3)
    a.legend(loc="lower left")
    guardar(fig, "enob")


@grafica
def osr():
    fig, (a, b) = panel(2)
    a.fill_between([0, 0.5], 0, 1, color=G3, lw=0)
    a.fill_between([0, 0.125], 0, 1, color=G1, lw=0)
    a.plot([0, 0.5], [1, 1], "k")
    a.text(0.13, 1.08, "B = $f_s$/8", fontsize=7)
    a.set_xlim(0, 0.52)
    a.set_ylim(0, 1.3)
    a.set_xlabel("f / $f_s$")
    a.set_ylabel("ruido por hercio")
    ks = np.arange(0, 7)
    b.plot(ks, 10 * np.log10(2.0 ** ks), color=G1, lw=0.7, label="10·log₁₀ 2ᴷ")
    for r, m in ((0.0, "x"), (C.AD9226["ruido_lsb"], "s"), (1.0, "o")):
        g = [C.ganancia_promedio(int(k), r)[0] if k else 0 for k in ks]
        b.plot(ks, g, m, ms=3, color="k", mfc="white" if m == "s" else "k",
               label=f"ruido {coma(r)} LSB")
    b.set_xlabel("K (suma de 2ᴷ muestras)")
    b.set_ylabel("ganancia (dB)")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "osr")


# ---------------------------------------------------------------- sigma-delta
@grafica
def sd():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    n = 400
    x = [int(v) for v in np.round(0.7 * 32767 * np.sin(2 * np.pi * np.arange(n) / n))]
    y = np.array(C.SD.sigma_delta(x, ORDEN=2)) * 2 - 1.0
    k = np.arange(n)
    a.vlines(k[y > 0], 0, 1, color=G2, lw=0.4)
    a.vlines(k[y < 0], -1, 0, color=G2, lw=0.4)
    m = 16
    media = np.convolve(y, np.ones(m) / m, mode="same")
    a.plot(k, media, "k", lw=1.0, label="media de 16 bits")
    a.plot(k, np.array(x) / 32768, color="k", lw=0.6, ls="--", label="x")
    a.set_xlabel("n (ciclos)")
    a.set_ylabel("y (±1)")
    a.set_xlim(0, n)
    a.legend(loc="lower left", ncol=2, bbox_to_anchor=(0.0, -0.02))
    a.set_ylim(-1.35, 1.1)
    guardar(fig, "sd")


@grafica
def ntf():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.logspace(-4, math.log10(0.5), 300)
    for L, est in ((1, "-"), (2, "--")):
        a.semilogx(f, 20 * L * np.log10(2 * np.sin(np.pi * f)), "k", ls=est, label=f"L = {L}")
    a.axhline(0, color=G1, lw=0.5)
    a.text(1.2e-3, -38, "20 dB/década", fontsize=7)
    a.text(1.2e-3, -95, "40 dB/década", fontsize=7)
    a.set_xlabel("f / $f_s$")
    a.set_ylabel("|NTF| (dB)")
    a.set_ylim(-140, 15)
    a.legend(loc="lower right")
    guardar(fig, "ntf")


@grafica
def ruido_banda():
    fig, (a, b) = panel(2)
    f = np.linspace(0, 0.5, 600)
    for ax, L in ((a, 1), (b, 2)):
        d = (2 * np.sin(np.pi * f)) ** (2 * L)
        ax.plot(f, d, "k")
        m = f <= 1 / 8
        ax.fill_between(f[m], 0, d[m], color=G1, lw=0)
        ax.axhline(1, color=G2, lw=0.5, ls=":")
        ax.axvline(1 / 8, color=G1, lw=0.5, ls=":")
        ax.set_xlabel("f / $f_s$")
        ax.set_title(f"L = {L}, OSR = 4", fontsize=7)
        ax.set_yscale("log")
        ax.set_ylim(1e-3, 30)
    a.set_ylabel("$|NTF|^2$")
    guardar(fig, "ruido-banda")


@grafica
def snr_sd():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    osr = 2.0 ** np.arange(2, 11)
    for L, m in ((0, "^"), (1, "o"), (2, "s")):
        a.semilogx(osr, [C.snr_sd_teoria(L, o) for o in osr], "k", lw=0.7, base=2)
        if L:
            a.semilogx(osr, [C.snr_sd_medida(L, int(o)) for o in osr], m, ms=3, color="k", mfc="white", base=2)
    a.text(90, -9, "L = 0: 3 dB/octava", fontsize=7)
    a.text(5, 55, "L = 1: 9 dB/octava", fontsize=7)
    a.text(5, 90, "L = 2: 15 dB/octava", fontsize=7)
    a.set_xlabel("OSR")
    a.set_ylabel("SNR (dB)")
    a.set_ylim(-15, 135)
    guardar(fig, "snr-sd")


@grafica
def rc():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    fs = C.F_TANG
    fc = 1 / (2 * math.pi * C.R_RC * C.C_RC)
    f = np.logspace(2, math.log10(fs / 2), 400)
    h = 10 * np.log10(1 / (1 + (f / fc) ** 2))
    a.semilogx(f, h, color=G1, lw=0.7, label="RC")
    for L, est in ((1, "-"), (2, "--")):
        ntf = 20 * L * np.log10(2 * np.sin(np.pi * f / fs))
        a.semilogx(f, ntf + h, "k", ls=est, label=f"ruido L = {L} tras RC")
    a.axvline(20e3, color=G2, lw=0.5, ls=":")
    a.set_xlabel("f (Hz), $f_s$ = 27 MHz")
    a.set_ylabel("dB")
    a.set_ylim(-150, 10)
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "rc")


if __name__ == "__main__":
    nombres = sys.argv[1:] or list(GRAFICAS)
    for n in nombres:
        GRAFICAS[n.replace("-", "_")]()
        print("png/25-g-" + n.replace("_", "-") + ".png")
