"""Gráficas pequeñas del capítulo 49: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap49.py (modelo de hdl/49a-lvds-iq, hojas de datos citadas allí y NumPy).
Salida: png/49-g-<nombre>.png.   Uso: python figuras/49_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap49 as C  # noqa: E402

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
    fig.savefig(PNG / f"49-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def dclk():
    fig, a = panel(1)
    fs = np.linspace(0, 70, 200)
    for nc, est, et in ((1, "-", "1R1T"), (2, "--", "2R2T")):
        a.plot(fs, C.f_dclk(fs * 1e6, nc) / 1e6, "k", ls=est, label=et)
    a.axhline(C.DCLK_LVDS / 1e6, color=G1, lw=0.7)
    a.text(1, C.DCLK_LVDS / 1e6 + 6, "DATA_CLK máximo en LVDS, 245,76 MHz", color=G1)
    a.axvline(C.FS_MAX / 1e6, color=G2, lw=0.7, ls=":")
    a.text(C.FS_MAX / 1e6 - 1, 30, "61,44 MS/s", color=G1, ha="right")
    a.plot([C.FS_MAX / 1e6], [C.DCLK_LVDS / 1e6], "ko", ms=3)
    a.set_xlabel("muestras complejas por segundo y canal (MS/s)")
    a.set_ylabel("DATA_CLK (MHz)")
    a.set_ylim(0, 290)
    a.legend(loc="center left")
    guardar(fig, "dclk")


@grafica
def ventana():
    fig, a = panel(1)
    f = np.linspace(40, 320, 300) * 1e6
    a.plot(f / 1e6, PULSO_NS(f), color=G1, ls="--", label="semiperiodo mínimo (45 % de tCP)")
    a.plot(f / 1e6, C.ventana(f) * 1e9, "k", label="ventana de datos válidos")
    a.axhline(0, color="k", lw=0.4)
    for fr, et in ((C.DCLK_CMOS, "CMOS"), (C.DCLK_LVDS, "LVDS")):
        a.plot([fr / 1e6], [C.ventana(fr) * 1e9], "ko", ms=3)
        a.annotate(f"{et}: {coma(round(C.ventana(fr) * 1e9, 2))} ns", (fr / 1e6, C.ventana(fr) * 1e9),
                   (fr / 1e6 + 12, C.ventana(fr) * 1e9 + 0.9), fontsize=7,
                   arrowprops=dict(arrowstyle="-", lw=0.5))
    a.fill_between(f / 1e6, C.ventana(f) * 1e9, PULSO_NS(f), color="0.9")
    a.text(150, 3.6, "gris: 1,5 ns de incertidumbre de tDDRX", fontsize=7)
    a.set_xlabel("DATA_CLK (MHz)")
    a.set_ylabel("tiempo (ns)")
    a.set_ylim(-0.6, 6.5)
    a.legend(loc="upper right")
    guardar(fig, "ventana")


def PULSO_NS(f):
    return C.PULSO_MIN / f * 1e9


@grafica
def ensamblado():
    fig, (a, b) = panel(2)
    x = np.arange(-2048, 2048)
    h, l = x >> 6, x & 63
    a.plot(x, l, color=G2, lw=0.3)
    a.plot(x, h, "k", lw=1.0)
    a.text(-2000, 70, "l: 6 bits bajos, sin signo (gris)", fontsize=7)
    a.text(-2000, -45, "h: 6 bits altos, con signo", fontsize=7)
    a.set_ylim(-50, 85)
    a.set_xlabel("muestra x")
    a.set_ylabel("palabra de 6 bits")
    sw = np.array([C.LVDS.s12(int(lo) << 6 | (int(hi) & 63)) for hi, lo in zip(h, l)])
    b.plot(x, sw, "k.", ms=0.3)
    b.plot(x, x, color=G2, lw=0.6)
    b.set_xlabel("muestra x")
    b.set_ylabel("con las mitades cambiadas")
    guardar(fig, "ensamblado")


@grafica
def intercambio():
    fig, (a, b) = panel(2)
    n, k = 256, 20
    i, q = C.tono(n, k)
    f = np.fft.fftshift(np.fft.fftfreq(n))
    for ax, (ii, qq), tit in ((a, (i, q), "x = I + jQ"), (b, (q, i), "intercambiadas: Q + jI")):
        d = np.fft.fftshift(C.espectro_db(ii, qq))
        ax.plot(f, np.maximum(d, -80), "k", lw=0.7)
        ax.set_title(tit, fontsize=7)
        ax.set_xlabel("f / fs")
        ax.axvline(0, color=G2, lw=0.5)
    a.set_ylabel("dB")
    guardar(fig, "intercambio")


@grafica
def imagen():
    fig, a = panel(1)
    f = np.linspace(0.002, 0.249, 300)
    for d, est in ((1, "-"), (2, "--")):
        a.plot(f, C.rechazo_teo(f, d), "k", ls=est, label=f"teoría, Q {d} muestra{'s' if d > 1 else ''} tarde")
    n = 4096
    for k in (8, 32, 128, 256, 512, 768):
        a.plot([k / n], [C.rechazo_medido(k)], "ko", ms=3, mfc="white")
        a.plot([k / n], [C.rechazo_medido(k, d=2)], "ks", ms=3, mfc="white")
    a.set_xlabel("frecuencia del tono, f / fs")
    a.set_ylabel("rechazo de la imagen (dB)")
    a.set_ylim(0, 55)
    a.legend(loc="upper right")
    a.text(0.13, 20, "marcas: medidas con FFT", fontsize=7)
    guardar(fig, "imagen")


@grafica
def caudal():
    fig, a = panel(1)
    fs = np.linspace(0, 62, 200)
    for nc, est in ((1, "-"), (2, "--")):
        a.plot(fs, 2 * 16 * nc * fs, "k", ls=est, label=f"{nc} canal{'es' if nc > 1 else ''}")
    a.axhline(C.USB / 1e6, color=G1, lw=0.7)
    a.text(38, C.USB / 1e6 + 60, "USB 2.0: 480 Mbit/s", color=G1)
    a.plot([C.FS_USB_ADI / 1e6], [32 * C.FS_USB_ADI / 1e6], "ko", ms=3)
    a.plot([C.FS_MAX / C.DECIM / 1e6], [32 * C.FS_MAX / C.DECIM / 1e6], "ks", ms=3, mfc="white")
    a.text(40, 150, "●: 4 MS/s sin pérdidas (ADI)\n□: 61,44 MS/s diezmados por 8", fontsize=7)
    a.set_xlabel("fs (MS/s)")
    a.set_ylabel("caudal (Mbit/s)")
    a.set_ylim(0, 2200)
    a.legend(loc="upper left")
    guardar(fig, "caudal")


@grafica
def pulso():
    fig, (a, b) = panel(2)
    T = C.T_PULSO
    f = np.linspace(-8e6, 8e6, 800)
    s = (T * np.sinc(f * T)) ** 2 / T
    a.plot(f / 1e6, s / s.max(), "k")
    m = np.abs(f) <= 1e6
    a.fill_between(f[m] / 1e6, 0, (s / s.max())[m], color="0.8")
    a.text(1.4, 0.7, "área en ±fs/2\ncon fs = 2 MS/s", fontsize=7)
    a.set_xlabel("f (MHz)")
    a.set_ylabel("densidad de energía")
    fs = np.linspace(0.2, 10, 120)
    b.plot(fs, [100 * C.energia_pulso(v * 1e6) for v in fs], "k")
    for v in (1, 2, 4, 8):
        b.plot([v], [100 * C.energia_pulso(v * 1e6)], "ko", ms=3)
    b.axhline(100, color=G2, lw=0.5)
    b.set_xlabel("fs (MS/s)")
    b.set_ylabel("energía dentro (%)")
    b.set_ylim(0, 105)
    guardar(fig, "pulso")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
        print("ok", nombre)
