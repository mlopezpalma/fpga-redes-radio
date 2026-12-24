"""Gráficas pequeñas del capítulo 22: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap22.py (lo que Vivado exporta del registrador de la KV260 y el modelo de hdl/22a-registrador-adc).
Salida: png/22-g-<nombre>.png.   Uso: python figuras/22_graficas.py [nombre ...]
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

from calculos import cap22 as C  # noqa: E402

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
    fig.savefig(PNG / f"22-g-{nombre}.png", dpi=300)
    plt.close(fig)


def _f_pl():
    e = C.ev("22a-kv260") or {}
    cw = e.get("clk_wiz") or {}
    c = C.cifras()
    f_in = float(c["f_pl0"].split()[0].replace(",", ".")) if "f_pl0" in c else 100.0
    return f_in, cw


@grafica
def vco():
    """Izquierda: f_VCO = f_in·M/D frente a M, con la banda permitida; derecha: las f_out alcanzables cerca de 150."""
    f_in, cw = _f_pl()
    mm, dd, oo = (float(cw["MMCM_CLKFBOUT_MULT_F"]), int(float(cw["MMCM_DIVCLK_DIVIDE"])),
                  float(cw["MMCM_CLKOUT0_DIVIDE_F"])) if cw else (12.0, 1, 8.0)
    fig, (a, b) = panel(2)
    m = np.arange(2, 128.125, 0.125)
    for d, g in ((1, "k"), (2, G1), (dd, G2)):
        a.plot(m, f_in * m / d, color=g, label=f"D = {d}")
    a.axhspan(C.VCO_MIN, C.VCO_MAX, color="0.9", zorder=0)
    a.set_ylim(0, 2400)
    a.set_xlabel("M (CLKFBOUT_MULT_F)")
    a.set_ylabel("$f_{VCO}$ (MHz)")
    a.text(60, 1950, "VCO permitido: franja gris", fontsize=7, ha="center")
    a.plot([mm], [f_in * mm / dd], "o", color="k", ms=3)
    a.legend(loc="lower right", fontsize=7)
    # para cada D y cada M con el VCO en banda, el O (en pasos de 0,125) más cercano a 150 MHz
    fo, err = [], []
    for d in range(1, int(f_in // C.PFD_MIN) + 1):    # PFD de 10 MHz como mínimo (DS925)
        for k in range(16, 1025):
            vco = f_in * (k / 8) / d
            if C.VCO_MIN <= vco <= C.VCO_MAX:
                o = round(vco / 150.0 * 8) / 8
                fo.append(vco / o)
                err.append(abs(vco / o - 150.0) * 1e3)
    b.plot(fo, err, ".", color=G1, ms=1.5)
    b.plot([f_in * mm / dd / oo], [abs(f_in * mm / dd / oo - 150) * 1e3], "s", color="k", ms=4, mfc="white")
    b.set_yscale("log")
    b.set_xlim(149.5, 150.5)
    b.set_xlabel("$f_{out}$ alcanzable (MHz)")
    b.set_ylabel("|error| frente a 150 MHz (kHz)")
    guardar(fig, "vco")


@grafica
def ventana():
    """Fracción de la ventana que ocupa un periférico: S/2^⌈log2 S⌉, con el mínimo de 4 KiB."""
    fig, (a, b) = panel(2)
    s = np.unique(np.round(np.logspace(1, 7, 800)).astype(int))
    w = np.array([C.ventana(int(x)) for x in s])
    a.loglog(s, w, "k")
    a.loglog(s, s, color=G2, ls="--")
    a.set_xlabel("bytes que usa el esclavo, S")
    a.set_ylabel("ventana asignada (bytes)")
    a.text(15, 3e6, "mínimo de este diseño: 4 KiB", fontsize=7)
    b.semilogx(s, 100 * s / w, "k")
    b.set_ylim(0, 105)
    b.set_xlabel("bytes que usa el esclavo, S")
    b.set_ylabel("ventana ocupada (%)")
    guardar(fig, "ventana")


@grafica
def caudal():
    """Caudal que pide el ADC frente a lo que aceptan el maestro del DMA y el puerto HP, a 150 MHz."""
    c = C.cifras()
    f = float(c["f_pl"].split()[0].replace(",", ".")) if "f_pl" in c else 150.0
    fig, (a, b) = panel(2)
    fs = np.logspace(3, 8, 200)
    a.loglog(fs, fs * 2, "k")
    a.axhline(C.caudal_hp(f, 64), color=G1, ls="--")
    a.axhline(C.caudal_hp(f), color=G2, ls="-.")
    a.axvline(C.ADC_MSPS * 1e6, color="0.6", lw=0.6)
    a.set_ylim(1e3, 1e12)
    a.text(1.2e3, C.caudal_hp(f) * 3, "HP0, 128 bits", fontsize=7, va="bottom")
    a.text(1.2e3, C.caudal_hp(f, 64) / 3, "DMA, 64 bits", fontsize=7, va="top")
    a.text(1.5e3, 3e5, "ADC: 2 B\npor muestra", fontsize=7)
    a.set_xlabel("$f_s$ (muestras/s)")
    a.set_ylabel("caudal (B/s)")
    fr = np.linspace(50, 300, 100)
    for w, g, ls in ((32, G2, ":"), (64, G1, "--"), (128, "k", "-")):
        b.plot(fr, C.caudal_hp(fr, w) / 1e9, color=g, ls=ls)
        b.text(305, C.caudal_hp(300, w) / 1e9, f"{w} bits", fontsize=7, va="center", ha="left")
    b.axvline(f, color="0.6", lw=0.6)
    b.set_xlim(50, 360)
    b.set_xlabel("frecuencia del puerto (MHz)")
    b.set_ylabel("caudal máximo (GB/s)")
    guardar(fig, "caudal")


@grafica
def muestreo():
    """f_s,max = f_clk/(33·DIV + 2) y f_SCLK = f_clk/(2·DIV) frente a DIV, con los límites del AD7476A."""
    c = C.cifras()
    f = float(c["f_pl"].split()[0].replace(",", ".")) if "f_pl" in c else 150.0
    fig, (a, b) = panel(2)
    div = np.arange(1, 13)
    sclk = f / (2 * div)
    a.plot(div, sclk, "ko-", ms=2.5)
    a.axhline(C.SCLK_MAX_MHZ, color=G1, ls="--")
    a.text(7, C.SCLK_MAX_MHZ + 3, "SCLK máx. del ADC", fontsize=7)
    a.set_xlabel("DIVISOR")
    a.set_ylabel("$f_{SCLK}$ (MHz)")
    fsm = np.array([C.fs_max(f * 1e6, int(d)) for d in div]) / 1e3
    b.plot(div, fsm, "ko-", ms=2.5, label="límite del IP")
    b.axhline(C.ADC_MSPS * 1e3, color=G1, ls="--", label="límite del ADC")
    dmin = int(c["div_min"])
    b.plot([dmin], [C.fs_max(f * 1e6, dmin) / 1e3], "s", color="k", ms=4, mfc="white")
    b.set_xlabel("DIVISOR")
    b.set_ylabel("$f_{s,max}$ (kS/s)")
    for x in (a, b):
        x.set_xticks(range(1, 13, 2))
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "muestreo")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
        print("png/22-g-" + n + ".png")
