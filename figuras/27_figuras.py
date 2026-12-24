"""Figuras grandes del capítulo 27: arquitectura de 27a, ecualizador de cuatro bandas medido en el modelo,
sensibilidad de un filtro de orden alto, espectro del ruido de redondeo, mapa de ciclos límite y el diagrama
de tiempos de la traza del banco (evidencia/trazas/27a-biquad-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/22-<nombre>.png.
Uso: python figuras/27_figuras.py [nombre ...]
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

from calculos import cap27 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
FS = C.FS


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
    fig.savefig(PNG / f"27-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 12.4)
    a.set_ylim(0.3, 6.0)
    a.axis("off")
    a.text(0.0, 4.4, "x", va="center")
    flecha(a, 0.25, 4.4, 0.6, 4.4)
    caja(a, 0.6, 3.6, 1.6, 1.6, "x[n]\nx[n−1]\nx[n−2]", fs=7)
    registro(a, 2.3, 3.6, 1.6)
    flecha(a, 2.48, 4.4, 2.85, 4.4)
    caja(a, 2.85, 3.6, 2.2, 1.6, "b₀x[n] + b₁x[n−1]\n+ b₂x[n−2]\n3 DSP", gris="0.9", fs=7)
    registro(a, 5.15, 3.6, 1.6)
    a.text(5.24, 5.4, "ff", ha="center", fontsize=7)
    flecha(a, 5.33, 4.4, 5.9, 4.4)
    caja(a, 5.9, 3.6, 2.3, 1.6, "ff − a₁y[n−1]\n− a₂y[n−2]\n+ 2e[n−1] − e[n−2]", gris="0.9", fs=7)
    flecha(a, 8.2, 4.4, 8.55, 4.4)
    caja(a, 8.55, 3.6, 1.6, 1.6, "redondeo\ny saturación", fs=7)
    registro(a, 10.25, 3.6, 1.6)
    flecha(a, 10.43, 4.4, 11.0, 4.4)
    a.text(11.05, 4.4, "y", va="center")
    # el lazo
    a.plot([10.6, 10.6, 7.05, 7.05], [4.4, 2.4, 2.4, 3.6], "k", lw=0.7)
    flecha(a, 7.05, 2.5, 7.05, 3.6)
    caja(a, 7.3, 1.75, 2.75, 0.75, "y[n−2], e[n−1], e[n−2]", fs=7)
    registro(a, 10.15, 1.75, 0.75)
    a.text(8.85, 1.3, "lazo: un registro, dos DSP, sumas y redondeo", ha="center", fontsize=7)
    for x, tx in ((1.4, "etapa 1\nretardo de x"), (3.95, "etapa 2\nno recursiva"), (8.2, "etapa 3: el lazo")):
        a.text(x, 5.6, tx, ha="center", fontsize=7)
    a.text(6.2, 0.55, "rectángulo gris = registro; latencia de 3 ciclos; el lazo no se puede segmentar",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- ecualizador de cuatro bandas
@figura
def ecualizador():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.6), sharex=True, gridspec_kw={"height_ratios": [2, 1]})
    f = np.logspace(1, math.log10(23900), 1500)
    total = np.ones_like(f, dtype=complex)
    coefs = []
    for f0, g, q in C.BANDAS:
        bb, aa = C.pico(f0, g, q)
        _, H = signal.freqz(bb, aa, worN=f, fs=FS)
        total *= H
        a.semilogx(f, 20 * np.log10(np.abs(H)), ":", color=G1, lw=0.7)
        coefs.append(C.entero(bb, aa))
    a.semilogx(f, 20 * np.log10(np.abs(total)), color=G2, lw=2.2, label="diseño en coma flotante")
    res = [C.re_banda(f0) for f0, _, _ in C.BANDAS]
    fm, dm = C.respuesta_modelo(coefs, n=1 << 16, res=res)
    _, d0 = C.respuesta_modelo(coefs, n=1 << 16)
    sel = (fm >= 10) & (fm <= 23900)
    a.semilogx(fm[sel], d0[sel], "--", color="k", lw=0.7, label="modelo de 27a, re = 0 en todas")
    a.semilogx(fm[sel], dm[sel], "k", lw=0.7, label="modelo de 27a, re = 1 en 100 Hz y 1 kHz")
    a.set_ylim(-11, 9)
    a.set_ylabel("|H| (dB)")
    a.legend(loc="lower left", fontsize=7)
    for f0, g, _ in C.BANDAS:
        a.text(f0, g + (0.8 if g > 0 else -1.8), f"{f0} Hz".replace("10000", "10 000"), ha="center", fontsize=7)
    ideal = np.interp(fm[sel], f, 20 * np.log10(np.abs(total)))
    b.semilogx(fm[sel], d0[sel] - ideal, "--", color="k", lw=0.6)
    b.semilogx(fm[sel], dm[sel] - ideal, "k", lw=0.6)
    b.set_ylabel("diferencia (dB)")
    b.set_xlabel("f (Hz), fs = 48 kHz")
    b.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "ecualizador")


# ---------------------------------------------------------------- orden alto: forma directa frente a cascada
@figura
def alto_orden():
    n, (bd, ad) = C.eliptico()
    sos = C.eliptico(sos=True)[1]
    sq = np.round(sos * 2 ** C.FC) / 2 ** C.FC
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4), gridspec_kw={"width_ratios": [1.3, 1]})
    w, h = signal.sosfreqz(sos, worN=4096, fs=FS)
    _, hq = signal.sosfreqz(sq, worN=4096, fs=FS)
    a.plot(w / 1000, 20 * np.log10(np.abs(h) + 1e-12), color=G2, lw=2.2, label="ideal")
    a.plot(w / 1000, 20 * np.log10(np.abs(hq) + 1e-12), "k", lw=0.7, label="3 biquads, 18 bits")
    a.set_xlim(0, 4)
    a.set_ylim(-80, 5)
    a.set_xlabel("f (kHz)")
    a.set_ylabel("|H| (dB)")
    a.legend(loc="upper right")
    t = np.linspace(-0.3, 0.3, 100)
    b.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    p0 = np.roots(ad)
    b.plot(p0.real, p0.imag, "o", mfc="none", mec="k", ms=5, label="ideal y cascada")
    for bits, mk in ((18, "x"), (24, "+")):
        aq, _ = C.cuantifica_directa(ad, bits)
        p = np.roots(aq)
        b.plot(p.real, p.imag, mk, color="k", ms=5, label=f"directa, {bits} bits")
    b.set_xlim(0.9, 1.1)
    b.set_ylim(-0.15, 0.15)
    b.set_aspect("equal")
    b.set_xlabel("Re z")
    b.set_ylabel("Im z")
    b.legend(loc="center left", fontsize=7, bbox_to_anchor=(1.0, 0.5), handlelength=1)
    guardar(fig, "alto-orden")


# ---------------------------------------------------------------- espectro del ruido de redondeo
@figura
def ruido_pico():
    coef = C.entero(*C.pico(100, -12, 2.0))
    _, aa = C.real(coef)
    rng = np.random.default_rng(22)
    xs = rng.integers(-4000, 4000, 1 << 18)
    bb, _ = C.real(coef)
    yf = signal.lfilter(bb, aa, xs.astype(float))
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    for re, est, et in ((0, "k", "sin realimentar"), (1, G1, "con realimentación del error")):
        y = np.array([v for v, _ in C.BQ.biquad([int(v) for v in xs], coef, re=re)], dtype=float)
        e = (y - yf)[4096:]
        f, P = signal.welch(e, fs=FS, nperseg=1 << 14)
        a.semilogx(f[1:], 10 * np.log10(P[1:] * FS / 2), color=est, lw=0.8, label=f"medido, {et}")
    f = np.logspace(0.5, math.log10(23900), 600)
    for num, et in (([1.0], "teoría 1/A"), ([1.0, -2, 1], "teoría (1 − z⁻¹)²/A")):
        _, H = signal.freqz(num, aa, worN=f, fs=FS)
        a.semilogx(f, 10 * np.log10(np.abs(H) ** 2 / 12 * 2), ":", color="k", lw=0.9)
    a.text(4, 108, "punteado: la teoría, |N|²·q²/12", fontsize=7)
    a.set_ylim(-70, 120)
    a.set_xlabel("f (Hz), fs = 48 kHz")
    a.set_ylabel("densidad del error (dB, LSB²)")
    a.legend(loc="upper right")
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "ruido-pico")


# ---------------------------------------------------------------- mapa de ciclos límite
@figura
def ciclos():
    mapa = C.mapa_ciclos()
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.2), sharey=True)
    for a, k, t in ((axs[0], 2, "redondeo al más cercano"), (axs[1], 3, "truncar hacia cero")):
        a.plot([-2, 0, 2, -2], [1, -1, 1, 1], color=G1, lw=0.6)
        a1 = np.array([m[0] for m in mapa])
        a2 = np.array([m[1] for m in mapa])
        amp = np.array([m[k] for m in mapa])
        z = amp == 0
        a.plot(a1[z], a2[z], ".", color=G2, ms=1.2)
        s = a.scatter(a1[~z], a2[~z], c=np.log10(amp[~z]), cmap="gray_r", vmin=-0.5, vmax=2.2, s=2.5)
        a.set_title(t, fontsize=7.5)
        a.set_xlabel("a₁")
        a.set_xlim(-2.1, 2.1)
    axs[0].set_ylabel("a₂")
    cb = fig.colorbar(s, ax=axs, shrink=0.85, pad=0.02)
    cb.set_ticks([0, 1, 2])
    cb.set_ticklabels(["1", "10", "100"])
    cb.set_label("ciclo límite (LSB)")
    for a in axs:
        a.spines[["top", "right"]].set_visible(False)
        a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.savefig(PNG / "27-ciclos.png", dpi=300, bbox_inches="tight", pad_inches=0.05)
    plt.close(fig)


# ---------------------------------------------------------------- diagrama de tiempos (traza real)
@figura
def ondas_biquad():
    ondas.dibujar("27a-biquad-arranque", PNG / "27-ondas-biquad.png",
                  [("clk", "reloj"), ("rst", "bit"), ("val_ent", "bit"), ("x", "analogica"), ("val_sal", "bit"),
                   ("y", "analogica")], desde=0, hasta=26, ancho_in=5.2, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
