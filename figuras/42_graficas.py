"""Gráficas pequeñas del capítulo 42: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap42.py (constantes del SI, datos verificados y el modelo de hdl/42a-mezclador-iq).
Salida: png/42-g-<nombre>.png.   Uso: python figuras/42_graficas.py [nombre ...]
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

from calculos import cap42 as C  # noqa: E402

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
    fig.savefig(PNG / f"42-g-{nombre}.png", dpi=300)
    plt.close(fig)


def bulto(f, fc, ancho=0.6, asim=0.35):
    """Espectro de ejemplo: un bulto asimétrico centrado en fc (para que se vea cuál es cuál)."""
    u = (f - fc) / ancho
    return np.where(np.abs(u) < 1, (1 - u * u) * (1 + asim * u), 0.0)


@grafica
def analitica():
    f = np.linspace(-5, 5, 1001)
    real = bulto(f, 3) + bulto(-f, 3)
    fig, (a, b) = panel()
    a.fill_between(f, real, color=G2, lw=0)
    a.plot(f, real, "k")
    a.set_title("x(t) real: |X(f)| simétrico", fontsize=7)
    b.fill_between(f, 2 * bulto(f, 3), color=G2, lw=0)
    b.plot(f, 2 * bulto(f, 3), "k")
    b.plot(f, real, ls=":", color=G1)
    b.set_title("analítica: 2X(f) solo en f > 0", fontsize=7)
    for x in (a, b):
        x.set_xlabel("f / B")
        x.set_ylim(0, 2.9)
        x.axvline(0, color=G1, lw=0.5)
    a.set_ylabel("|X(f)|")
    guardar(fig, "analitica")


@grafica
def hilbert():
    f = np.linspace(-3, 3, 601)
    fig, (a, b) = panel()
    a.plot(f, -np.sign(f), "k")
    a.set_xlabel("f")
    a.set_ylabel("Im H(f)")
    a.set_yticks([-1, 0, 1])
    a.text(-2.9, 0.75, "+j: adelanta 90°", fontsize=7)
    a.text(0.15, -0.8, "−j: retrasa 90°", fontsize=7)
    t = np.linspace(0, 2, 400)
    b.plot(t, np.cos(2 * np.pi * t), "k", label="cos ωt")
    b.plot(t, np.sin(2 * np.pi * t), color=G1, ls="--", label="H{cos} = sen ωt")
    b.set_xlabel("t / T")
    b.legend(loc="lower left", ncol=2, fontsize=7)
    b.set_ylim(-1.6, 1.3)
    guardar(fig, "hilbert")


@grafica
def iq():
    t = np.linspace(0, 1, 2000)
    amp = 0.6 + 0.4 * np.cos(2 * np.pi * 2 * t)
    fase = 1.2 * np.sin(2 * np.pi * t)
    x = amp * np.cos(2 * np.pi * 25 * t + fase)
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.8, 1]})
    a.plot(t, x, color=G1, lw=0.5)
    a.plot(t, amp, "k")
    a.plot(t, -amp, "k")
    a.set_xlabel("t")
    a.set_ylabel("x(t)")
    a.text(0.02, 1.08, "envolvente a(t) = |s(t)|", fontsize=7)
    a.set_ylim(-1.2, 1.3)
    s = amp * np.exp(1j * fase)
    b.plot(s.real, s.imag, "k")
    b.plot(s.real[::200], s.imag[::200], "o", ms=2.5, color="k")
    b.axhline(0, color=G2, lw=0.5)
    b.axvline(0, color=G2, lw=0.5)
    b.set_xlabel("I")
    b.set_ylabel("Q")
    b.set_aspect("equal")
    b.set_xlim(-1.1, 1.1)
    b.set_ylim(-1.1, 1.1)
    guardar(fig, "iq")


@grafica
def bajada():
    f = np.linspace(-8, 8, 1601)
    fig, (a, b) = panel()
    x = bulto(f, 4) + bulto(-f, 4)
    a.fill_between(f, x, color=G2, lw=0)
    a.plot(f, x, "k")
    a.set_title(r"x(t): bultos en $\pm f_c$", fontsize=7)
    y = 2 * bulto(f, 0) + 2 * bulto(-f, 8)
    b.fill_between(f, y, color=G2, lw=0)
    b.plot(f, y, "k")
    b.plot([-1.5, -1.5, 1.5, 1.5], [0, 2.6, 2.6, 0], ls="--", color=G1)
    b.text(1.7, 2.3, "paso bajo", fontsize=7)
    b.set_title(r"tras $\times\,2e^{-j2\pi f_c t}$: s en 0, s* en $-2f_c$", fontsize=7)
    for x_ in (a, b):
        x_.set_xlabel("f / B")
        x_.set_ylim(0, 3)
    a.set_ylabel("|X(f)|")
    guardar(fig, "bajada")


@grafica
def imagen():
    fig, (a, b) = panel()
    flo, d = 5.0, 1.0
    for x_, f, txt in ((a, flo + d, "RF"), (a, flo - d, "imagen")):
        x_.annotate("", (f, 1), (f, 0), arrowprops={"arrowstyle": "-|>", "lw": 0.9,
                                                    "color": "k" if txt == "RF" else G1})
        x_.text(f, 1.07, txt, ha="center", fontsize=7)
    a.annotate("", (flo, 0.6), (flo, 0), arrowprops={"arrowstyle": "-", "lw": 1.6, "color": G1})
    a.text(flo, 0.66, "LO", ha="center", fontsize=7)
    a.annotate("", (d, 0.9), (d, 0), arrowprops={"arrowstyle": "-|>", "lw": 0.9})
    a.text(d, 0.97, "FI: las dos", ha="center", fontsize=7)
    a.set_title(r"mezclador real: $|f - f_{LO}|$", fontsize=7)
    b.annotate("", (d, 1), (d, 0), arrowprops={"arrowstyle": "-|>", "lw": 0.9})
    b.annotate("", (-d, 1), (-d, 0), arrowprops={"arrowstyle": "-|>", "lw": 0.9, "color": G1})
    b.text(d, 1.07, "RF → +Δ", ha="center", fontsize=7)
    b.text(-d, 1.07, "imagen → −Δ", ha="center", fontsize=7)
    b.set_title(r"mezclador IQ: $f - f_{LO}$ con signo", fontsize=7)
    a.set_xlim(-0.5, 7)
    b.set_xlim(-3, 3)
    for x_ in (a, b):
        x_.set_ylim(0, 1.3)
        x_.set_yticks([])
        x_.set_xlabel("f")
        x_.axhline(0, color="k", lw=0.6)
    guardar(fig, "imagen")


@grafica
def irr():
    fi = np.linspace(0.01, 10, 400)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for eps, ls in ((0.0, "-"), (0.01, "--"), (0.05, ":")):
        a.plot(fi, [C.irr(eps, x) for x in fi], color="k", ls=ls, label=f"ε = {coma(eps * 100)} %")
    a.axhline(40, color=G2, lw=0.6)
    a.set_xlabel("error de fase φ (grados)")
    a.set_ylabel("rechazo de imagen (dB)")
    a.set_ylim(10, 70)
    a.legend(loc="upper right")
    guardar(fig, "irr")


@grafica
def johnson():
    b = np.logspace(3, 8, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for r, ls in ((50, "-"), (1e3, "--"), (1e6, ":")):
        a.loglog(b, [C.v_ruido(r, x) * 1e6 for x in b], "k", ls=ls, label=f"R = {coma(r) if r < 1e6 else '1 M'} Ω")
    a.plot([1e6], [C.v_ruido(50, 1e6) * 1e6], "o", ms=3, color="k")
    a.set_xlabel("ancho de banda B (Hz)")
    a.set_ylabel("tensión eficaz (µV)")
    a.legend(loc="upper left")
    guardar(fig, "johnson")


@grafica
def planck():
    f = np.logspace(8, 14, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogx(f, [C.planck(x) for x in f], "k", label="T = 290 K")
    a.semilogx(f, [C.planck(x, 4) for x in f], color=G1, ls="--", label="T = 4 K")
    a.axvline(2.4e9, color=G2, lw=0.6)
    a.text(2.6e9, 0.15, "2,4 GHz", fontsize=7)
    a.set_xlabel("frecuencia (Hz)")
    a.set_ylabel("potencia / kTB")
    a.legend(loc="lower left")
    guardar(fig, "planck")


@grafica
def ktb():
    b = np.logspace(0, 8, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogx(b, [C.ruido_dbm(x) for x in b], "k")
    for x, t in ((200e3, "200 kHz"), (20e6, "20 MHz")):
        y = C.ruido_dbm(x)
        a.plot([x], [y], "o", ms=3, color="k")
        a.text(x / 2, y + 5, f"{t}: {coma(round(y, 1))} dBm", fontsize=7, ha="right", va="bottom")
    a.set_xlabel("ancho de banda B (Hz)")
    a.set_ylabel("kT₀B (dBm)")
    a.set_ylim(-180, -85)
    guardar(fig, "ktb")


@grafica
def factor():
    te = np.linspace(0, 900, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(te, 10 * np.log10(1 + te / C.T0), "k")
    for nf in (1.0, 2.5, 3.0):
        t = C.nf_a_te(nf)
        a.plot([t], [nf], "o", ms=3, color="k")
        a.text(t + 15, nf - 0.45, f"{coma(nf)} dB ↔ {round(t)} K", fontsize=7)
    a.axvline(C.T0, color=G2, lw=0.6)
    a.set_xlabel("temperatura de ruido Tₑ (K)")
    a.set_ylabel("NF = 10·log₁₀ F (dB)")
    guardar(fig, "factor")


@grafica
def friis_ruido():
    g = np.linspace(0, 30, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(g, [C.friis_ruido([(1.0, x), (C.AD9363["nf_800"], 0)]) for x in g], "k", label="LNA de 1 dB + 2,5 dB")
    a.axhline(1.0, color=G1, ls="--", lw=0.7)
    a.text(22, 1.15, "límite: F₁", fontsize=7)
    a.axhline(C.AD9363["nf_800"], color=G2, lw=0.7)
    a.text(22, C.AD9363["nf_800"] + 0.12, "solo la 2.ª etapa", fontsize=7)
    a.set_xlabel("ganancia de la 1.ª etapa G₁ (dB)")
    a.set_ylabel("NF total (dB)")
    a.legend(loc="center right")
    guardar(fig, "friis-ruido")


@grafica
def sensibilidad():
    b = np.logspace(3, 7.5, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for nf, ls in ((C.AD9363["nf_800"], "-"), (1.13, "--")):
        a.semilogx(b, [C.sensibilidad(x, nf, C.SNR_EJ) for x in b], "k", ls=ls, label=f"NF = {coma(nf)} dB")
    a.semilogx(b, [C.ruido_dbm(x) for x in b], color=G2, label="kT₀B")
    s = C.sensibilidad(C.B_EJ, C.AD9363["nf_800"], C.SNR_EJ)
    a.plot([C.B_EJ], [s], "o", ms=3, color="k")
    a.set_xlabel("ancho de banda B (Hz)")
    a.set_ylabel("potencia (dBm)")
    a.legend(loc="upper left")
    guardar(fig, "sensibilidad")


@grafica
def friis_prop():
    d = np.logspace(0, 5, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for f, ls, t in ((433.92e6, ":", "433,92 MHz"), (868.3e6, "--", "868,3 MHz"), (2.44e9, "-", "2,44 GHz")):
        a.semilogx(d, [C.fspl(x, f) for x in d], "k", ls=ls, label=t)
    a.set_xlabel("distancia d (m)")
    a.set_ylabel("pérdida de espacio libre (dB)")
    a.legend(loc="upper left")
    guardar(fig, "friis-prop")


@grafica
def balance():
    d = np.logspace(1, 5, 200)
    pire = C.AD9363["pmax_800"] + C.DIPOLO_DBI
    pr = [pire + C.DIPOLO_DBI - C.PERDIDAS_EJ - C.fspl(x, C.F_EJ) for x in d]
    s = C.sensibilidad(C.B_EJ, C.AD9363["nf_800"], C.SNR_EJ)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogx(d, pr, "k", label="potencia recibida")
    a.axhline(s, color=G1, ls="--", lw=0.8, label="sensibilidad")
    a.axhline(s + C.MARGEN_EJ, color=G2, lw=0.8, label="sensibilidad + margen")
    dm = C.d_max(pire + C.DIPOLO_DBI - C.PERDIDAS_EJ - s - C.MARGEN_EJ, C.F_EJ)
    a.plot([dm], [s + C.MARGEN_EJ], "o", ms=3, color="k")
    a.text(dm * 1.2, s + C.MARGEN_EJ + 3, r"$d_{max}$", fontsize=7)
    a.set_xlabel("distancia d (m)")
    a.set_ylabel("dBm")
    a.legend(loc="upper right")
    guardar(fig, "balance")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
