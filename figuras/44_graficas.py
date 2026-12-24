"""Gráficas pequeñas del capítulo 44: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap44.py, que carga los modelos de hdl/44a-ddc y hdl/44b-sd-lvds.
Salida: png/44-g-<nombre>.png.   Uso: python figuras/44_graficas.py [nombre ...]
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

from calculos import cap44 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.75"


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
    fig.savefig(PNG / f"44-g-{nombre}.png", dpi=300)
    plt.close(fig)


def rayas(a, fs, alturas, **kw):
    for f, h in zip(fs, alturas):
        a.plot([f, f], [0, h], **kw)
        a.plot([f], [h], "o", ms=2.5, color=kw.get("color", "k"))


# ---------------------------------------------------------------- el DDC
@grafica
def ddc():
    fig, (a, b) = panel()
    fd = 0.21
    f = np.linspace(-0.5, 0.5, 2001)
    rayas(a, [-fd, fd], [0.5, 0.5], color="k", lw=1)
    a.set_title("entrada real: ±f_d", fontsize=7)
    a.set_xlabel("f / fs")
    a.set_ylim(0, 1.15)
    a.set_yticks([])
    h = C.respuesta_cadena(f)
    b.fill_between(f, 0, h, color=G2, lw=0)
    rayas(b, [0, C.f_digital(-2 * fd, 1.0)], [0.5, 0.5], color="k", lw=1)
    b.annotate("deseada", (0, 0.5), (0.08, 0.85), fontsize=7, arrowprops=dict(arrowstyle="->", lw=0.5))
    b.annotate("espejo −2f_d", (C.f_digital(-2 * fd, 1.0), 0.5), (-0.45, 0.95), fontsize=7,
               arrowprops=dict(arrowstyle="->", lw=0.5))
    b.set_title("tras el mezclador; gris: |H| de CIC + FIR", fontsize=7)
    b.set_xlabel("f / fs")
    b.set_ylim(0, 1.15)
    b.set_yticks([])
    guardar(fig, "ddc")


@grafica
def espejo():
    fig, (a, b) = panel()
    fd = np.linspace(0.005, 0.495, 2000)
    a.plot(fd, [C.espejo(v, 1.0) for v in fd], "k")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("f_d / fs")
    a.set_ylabel("espejo / fs")
    rech = -20 * np.log10(np.maximum(C.respuesta_cadena([C.espejo(v, 1.0) for v in fd]), 1e-12))
    b.plot(fd, np.minimum(rech, 200), "k")
    for k in range(1, 16):
        b.axvline(k / 32, color=G2, lw=0.4, zorder=0)
    fe = abs(C.f_digital(C.F_EMISORA)) / C.FS
    b.plot([fe], [-20 * math.log10(C.respuesta_cadena([C.espejo(fe, 1.0)])[0])], "ks", ms=3)
    b.annotate("FM: 30 MHz a 65 MS/s", (fe, 63), (0.05, 20), fontsize=7,
               arrowprops=dict(arrowstyle="->", lw=0.5))
    b.set_ylim(0, 200)
    b.set_xlabel("|f_d| / fs (gris: k/32)")
    b.set_ylabel("rechazo del espejo (dB)")
    guardar(fig, "espejo")


@grafica
def zona():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.linspace(0, 2.5, 3001)
    a.plot(f, [C.f_digital(v, 1.0) for v in f], "k")
    for z in range(5):
        if z % 2:
            a.axvspan(z / 2, (z + 1) / 2, color="0.9", lw=0)
        a.text(z / 2 + 0.25, 0.55, f"zona {z + 1}", ha="center", fontsize=7)
    a.set_ylim(-0.6, 0.68)
    a.set_xlabel("f / fs (gris: zonas pares, el espectro sale invertido)")
    a.set_ylabel("f_d / fs")
    guardar(fig, "zona")


@grafica
def inversion():
    fig, (a, b) = panel()
    estilos = {1: dict(color="0.85", ec="k", lw=0.6), 2: dict(color="0.45", ec="k", lw=0.6)}
    for z, x0 in ((1, 0.15), (2, 0.65)):
        a.fill([x0, x0 + 0.2, x0 + 0.2], [0, 0, 1], **estilos[z])
        a.text(x0 + 0.1, 1.1, f"zona {z}", ha="center", fontsize=7)
        lo, hi = C.f_digital(x0, 1.0), C.f_digital(x0 + 0.2, 1.0)
        off = 0 if z == 1 else 1.4
        b.fill([abs(lo), abs(hi), abs(hi)], [off, off, off + 1], **estilos[z])
        b.text(0.25, off + 1.1, f"la de la zona {z}", ha="center", fontsize=7)
    a.axvline(0.5, color=G1, ls=":", lw=0.6)
    a.set_xlim(0, 1)
    a.set_ylim(0, 1.4)
    a.set_yticks([])
    a.set_xlabel("f / fs (antes de muestrear)")
    b.set_xlim(0, 0.5)
    b.set_ylim(0, 2.8)
    b.set_yticks([])
    b.set_xlabel("|f_d| / fs (después de muestrear)")
    guardar(fig, "inversion")


@grafica
def armonicos():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f = np.linspace(C.FM[0], C.FM[1], 801)
    for k, ls in ((1, "-"), (2, "--"), (3, ":")):
        a.plot(f / 1e6, [C.plegada(k * v) / 1e6 for v in f], "k", ls=ls, label=f"k = {k}")
    fd = abs(C.f_digital(C.F_EMISORA)) / 1e6
    a.axhspan(fd - 0.1, fd + 0.1, color=G1, lw=0)
    a.axhline(fd, color=G1, lw=0.6)
    a.text(103.5, fd + 1.5, "canal de 100 MHz", fontsize=7)
    a.set_xlabel("frecuencia de la emisora (MHz)")
    a.set_ylabel("|k·f| plegada (MHz)")
    a.set_ylim(0, 40)
    a.legend(loc="upper left", ncol=3)
    guardar(fig, "armonicos")


@grafica
def ruido():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    b = np.linspace(0.05, 12, 600)
    a.plot(b, [C.ruido_plegado_db(v, 1.0) for v in b], "k")
    for z in range(1, 24):
        a.axvline(z / 2, color=G2, lw=0.3, zorder=0)
    v = 750e6 / C.FS
    a.plot([v], [C.ruido_plegado_db(750e6)], "ks", ms=3)
    a.text(v - 3.4, C.ruido_plegado_db(750e6) - 4, "AD9226 sin filtro", fontsize=7)
    a.set_xlabel("ancho de banda del ruido analógico / fs")
    a.set_ylabel("pérdida de SNR (dB)")
    guardar(fig, "ruido")


# ---------------------------------------------------------------- ganancia y bits
@grafica
def ganancia():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    d = np.logspace(0, 3, 200)
    a.semilogx(d, 10 * np.log10(np.maximum(d / 2, 1e-9)), "k", label="10·log₁₀(D/2)")
    si, so, _, sc = C.experimento_ganancia(sigma=4.0)
    a.semilogx([16, 32], [sc - si, so - si], "ko", ms=3.5, label="modelo de 44a (CIC, CIC+FIR)")
    a.semilogx([32], [C.ganancia_cadena_db()], "k^", ms=3.5, mfc="white", label="con la |H| real")
    a.set_xlabel("diezmado D")
    a.set_ylabel("ganancia (dB)")
    a.set_ylim(-3, 30)
    a.legend(loc="upper left")
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "ganancia")


@grafica
def presupuesto():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    db_ = np.linspace(0.5, 8, 200)
    sg = C.AD["ruido_lsb"]
    a.plot(db_, [C.perdida_bits_db(v, sigma=0) for v in db_], "k:", label="ADC ideal")
    a.plot(db_, [C.perdida_bits_db(v, sigma=sg) for v in db_], "k", label="con 0,25 LSB de ruido")
    ref = C.ganancia_cadena_db()
    for wm in (13, 14, 16, 18):
        si, so, _, _ = C.experimento_ganancia(sigma=sg, wm=wm)
        a.plot([wm - 12], [ref - (so - si)], "ko", ms=3.5, label="modelo de 44a" if wm == 13 else None)
    a.set_xlabel("bits de más en la cadena, Δb = W − N")
    a.set_ylabel("pérdida (dB)")
    a.legend()
    guardar(fig, "presupuesto")


# ---------------------------------------------------------------- sigma-delta con LVDS
@grafica
def lvds_bucle():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    n = 120
    bits, vs = C.bucle_np(1.25, n + 600, v0=0.0)
    bits, vs = bits[600:], vs[600:]
    a.step(np.arange(n), vs * 1000 - 1250, "k", where="post", label="v_RC − v_in (mV)")
    a.step(np.arange(n), bits * 20 - 40, color=G1, where="post", label="bit (patilla)")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("ciclo n")
    a.set_yticks([-40, -20, 0, 20])
    a.legend(loc="upper right", ncol=2)
    a.set_ylim(-45, 40)
    guardar(fig, "lvds-bucle")


@grafica
def lvds_media():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    v = np.linspace(0.3, 3.0, 200)
    for trc, mk in ((0.01, "o"), (0.02, "s")):
        a.plot(v, trc * (C.SD.VO / 2 - v) * 1000, "k", lw=0.8)
        vv = np.linspace(0.4, 2.9, 8)
        a.plot(vv, [C.error_media(x, trc) * 1000 for x in vv], "k" + mk, ms=3, mfc="white",
               label=f"T/RC = {coma(trc)}")
    a.axhline(0, color=G2, lw=0.5)
    a.axvline(C.SD.VO / 2, color=G2, lw=0.5)
    a.set_xlabel("v_in (V)")
    a.set_ylabel("VO·ρ − v_in (mV)")
    a.legend()
    guardar(fig, "lvds-media")


@grafica
def lvds_exacta():
    fig, (a, b) = panel()
    f = np.logspace(-5, np.log10(0.5), 400)
    for trc, ls in ((0.001, "--"), (0.01, "-"), (0.1, "-.")):
        al = math.exp(-trc)
        a.loglog(f, C.hinv2(f, al), "k", ls=ls, label=f"T/RC = {coma(trc)}")
        b.loglog(f, C.ntf2(f, al), "k", ls=ls)
    b.loglog(f, 4 * np.sin(np.pi * f) ** 2, color=G1, ls=":", label="integrador ideal")
    a.set_xlabel("f / fs")
    a.set_ylabel("|H_inv|²: la señal")
    a.legend(loc="upper left", fontsize=7)
    b.set_xlabel("f / fs")
    b.set_ylabel("|NTF|²: el error")
    b.set_ylim(1e-9, 10)
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "lvds-exacta")


@grafica
def lvds_amax():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    al = math.exp(-C.SD.T_RC)
    f = np.logspace(-4, np.log10(0.05), 300)
    a.loglog(f * 100, C.a_max(f, al), "k", label="A_max, ecuación")
    pts = [0.002, 0.004, 0.007, 0.01, 0.014]
    a.loglog(np.array(pts) * 100, [C.compresion_1db(p) for p in pts], "ko", ms=3, mfc="white",
             label="compresión de 1 dB, bucle simulado")
    a.axvline(100 * C.SD.T_RC / (2 * math.pi), color=G2, lw=0.6)
    a.text(100 * C.SD.T_RC / (2 * math.pi) * 1.1, 0.03, "f_c", fontsize=7)
    a.set_xlabel("frecuencia (MHz, con fs = 100 MS/s y RC = 1 µs)")
    a.set_ylabel("amplitud (V)")
    a.legend(loc="lower left")
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "lvds-amax")


@grafica
def lvds_snr():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    osr = np.logspace(1, 3.3, 200)
    amp = 0.25 / (C.SD.VO / 2)
    a.semilogx(osr, [C.snr_sd_teo(o, 1 - 1e-12, amp) for o in osr], "k:", label="ideal")
    a.semilogx(osr, [C.snr_sd_teo(o, math.exp(-C.SD.T_RC), amp) for o in osr], "k", label="T/RC = 0,01")
    pts = [16, 32, 64, 128, 256, 512, 1024]
    a.semilogx(pts, [C.snr_sd_medida(o) for o in pts], "ko", ms=3, label="bucle simulado")
    a.set_xlabel("sobremuestreo OSR")
    a.set_ylabel("SNR (dB)")
    a.legend(loc="upper left")
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "lvds-snr")


@grafica
def lvds_canal():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    al = math.exp(-C.SD.T_RC)
    f0 = np.logspace(-4, np.log10(0.05), 200)
    a.semilogx(f0 * 100, C.snr_canal_teo(f0, 2e-4, al, 0.1 / (C.SD.VO / 2)), "k", label="A = 0,1 V")
    a.semilogx(f0 * 100, C.snr_canal_max(f0, 2e-4, al), "k--", label="A = A_max(f)")
    pts = [0.0005, 0.001, 0.002, 0.005, 0.01]
    a.semilogx(np.array(pts) * 100, [C.snr_canal_medida(p, 2e-4) for p in pts], "ko", ms=3,
               label="bucle simulado, 0,1 V")
    a.set_xlabel("frecuencia del canal (MHz, con fs = 100 MS/s)")
    a.set_ylabel("SNR en 20 kHz (dB)")
    a.legend(loc="upper right", fontsize=7)
    a.set_ylim(30, 100)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "lvds-canal")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
