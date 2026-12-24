"""Gráficas pequeñas del capítulo 46: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap46.py (modelos de hdl/46a-mod-qpsk y hdl/46b-demod-qpsk, y evidencia/46-ber.json).
Salida: png/46-g-<nombre>.png.   Uso: python figuras/46_graficas.py [nombre ...]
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

from calculos import cap46 as C  # noqa: E402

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
    fig.savefig(PNG / f"46-g-{nombre}.png", dpi=300)
    plt.close(fig)


def sim(mod):
    d = C.ber_sim()[mod]
    return np.array([p["ebn0"] for p in d]), np.array([p["ber"] for p in d])


# ---------------------------------------------------------------- espacio de señales
@grafica
def base():
    T, fc = 1.0, 3
    t = np.linspace(0, T, 400)
    f1 = np.sqrt(2 / T) * np.cos(2 * np.pi * fc * t / T)
    f2 = -np.sqrt(2 / T) * np.sin(2 * np.pi * fc * t / T)
    s = 0.8 * f1 + 0.5 * f2
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [2, 1]})
    a.plot(t, f1, color=G2, label="φ₁ (coseno)")
    a.plot(t, f2, "--", color=G1, label="φ₂ (−seno)")
    a.plot(t, s, "k", label="s = 0,8 φ₁ + 0,5 φ₂")
    a.set_xlabel("t / T")
    a.legend(loc="upper center", ncol=2, fontsize=7, handlelength=1.4, columnspacing=0.8, borderaxespad=0.1)
    a.set_ylim(-2.2, 3.4)
    a.set_yticks([-2, -1, 0, 1, 2])
    s1, s2 = np.trapezoid(s * f1, t), np.trapezoid(s * f2, t)
    b.annotate("", (s1, s2), (0, 0), arrowprops={"arrowstyle": "->", "lw": 0.8})
    b.plot([s1, s1], [0, s2], ":", color=G1)
    b.plot([0, s1], [s2, s2], ":", color=G1)
    b.plot(s1, s2, "ko", ms=3)
    b.text(s1 + 0.05, s2 + 0.06, f"({coma(round(s1, 2))}; {coma(round(s2, 2))})")
    b.axhline(0, color=G2, lw=0.5)
    b.axvline(0, color=G2, lw=0.5)
    b.set_xlim(-0.3, 1.3)
    b.set_ylim(-0.3, 0.9)
    b.set_xlabel("∫ s φ₁ dt")
    b.set_ylabel("∫ s φ₂ dt")
    guardar(fig, "base")


@grafica
def ruido():
    rng = np.random.default_rng(41)
    T, fs, n0 = 1.0, 64, 2.0
    t = np.arange(fs) / fs
    f1 = np.sqrt(2 / T) * np.cos(2 * np.pi * 3 * t)
    f2 = -np.sqrt(2 / T) * np.sin(2 * np.pi * 3 * t)
    w = rng.standard_normal((20000, fs)) * np.sqrt(n0 / 2 * fs)    # blanco de densidad N0/2
    n1, n2 = w @ f1 / fs, w @ f2 / fs
    fig, (a, b) = panel()
    x = np.linspace(-4, 4, 200)
    a.hist(n1, bins=60, density=True, color=G2)
    a.plot(x, np.exp(-x ** 2 / n0) / np.sqrt(np.pi * n0), "k", label="normal de varianza N₀/2")
    a.set_xlabel(f"n₁ (N₀ = {coma(n0)}; varianza medida {coma(round(np.var(n1), 3))})")
    a.legend(loc="upper left", fontsize=7)
    a.set_ylim(0, 0.55)
    b.plot(n1[:2000], n2[:2000], ".", ms=1, color="k")
    b.set_aspect("equal")
    b.set_xlabel("n₁")
    b.set_ylabel("n₂")
    b.set_title(f"correlación medida {coma(round(np.corrcoef(n1, n2)[0, 1], 3))}")
    guardar(fig, "ruido")


@grafica
def adaptado():
    h = C.MOD.rrc_tomas(97, 16)
    g = np.convolve(h, h)
    t = (np.arange(len(g)) - len(g) // 2) / 16
    fig, (a, b) = panel()
    a.plot((np.arange(97) - 48) / 16, h / h.max(), "--", color=G1, label="pulso g(t)")
    a.plot(t, g / g.max(), "k", label="salida del filtro adaptado")
    a.plot(np.arange(-6, 7), C.rc_tiempo(np.arange(-6, 7), C.MOD.BETA), "ko", ms=2.5)
    a.set_xlim(-6, 6)
    a.set_xlabel("t / T (0 = instante de decisión)")
    a.legend(loc="upper left", fontsize=7)
    a.set_ylim(-0.3, 1.5)
    for beta, est in ((0.35, "k-"), (1.0, "k--")):
        hh = C.MOD.rrc_tomas(193, 32, beta)
        gg = np.convolve(hh, hh)
        c = len(gg) // 2
        perd = []
        for d in range(1, 17):
            s = np.concatenate([gg[c + d - 32::-32], gg[c + d::32]])
            perd.append(10 * np.log10(gg[c + d] ** 2 / (np.sum(s ** 2) - gg[c + d] ** 2)))
        b.plot(np.arange(1, 17) / 32, perd, est, label=f"β = {coma(beta)}")
    b.set_xlabel("error de muestreo τ / T")
    b.set_ylabel("señal / ISI (dB)")
    b.legend()
    guardar(fig, "adaptado")


@grafica
def par():
    x = np.linspace(-4, 4, 400)
    fig, (a, b) = panel()
    for m, est in ((-1.2, "k"), (1.2, "k")):
        a.plot(x, np.exp(-(x - m) ** 2 / 2), est)
    a.fill_between(x[x > 0], np.exp(-(x[x > 0] + 1.2) ** 2 / 2), color=G2)
    a.axvline(0, color=G1, ls="--", lw=0.6)
    a.annotate("", (1.2, 1.08), (-1.2, 1.08), arrowprops={"arrowstyle": "<->", "lw": 0.6})
    a.text(0, 1.13, "d", ha="center")
    a.text(2.3, 0.75, "error si el ruido\npasa de d/2", fontsize=7)
    a.set_ylim(0, 1.3)
    a.set_yticks([])
    a.set_xlabel("proyección sobre sⱼ − sᵢ (σ = 1)")
    d = np.linspace(0, 8, 200)
    b.semilogy(d, C.qfun(d / np.sqrt(2)), "k")
    b.set_xlabel("d / √N₀")
    b.set_ylabel("P(sᵢ → sⱼ)")
    b.set_ylim(1e-9, 1)
    guardar(fig, "par")


@grafica
def bpsk():
    eb = np.linspace(0, 11, 200)
    x, y = sim("bpsk")
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 2]})
    a.plot([-1, 1], [0, 0], "ko", ms=3)
    a.axhline(0, color=G2, lw=0.5)
    a.axvline(0, color=G1, ls="--", lw=0.6)
    a.annotate("", (1, 0.25), (-1, 0.25), arrowprops={"arrowstyle": "<->", "lw": 0.6})
    a.text(0, 0.32, r"$d = 2\sqrt{E_b}$", ha="center")
    a.text(-1, -0.25, r"$-\sqrt{E_b}$", ha="center")
    a.text(1, -0.25, r"$+\sqrt{E_b}$", ha="center")
    a.set_xlim(-1.6, 1.6)
    a.set_ylim(-0.6, 0.6)
    a.set_xticks([])
    a.set_yticks([])
    b.semilogy(eb, C.ber_bpsk(eb), "k", label=r"$Q(\sqrt{2E_b/N_0})$")
    b.semilogy(x, y, "ko", ms=3, mfc="white", label="simulación de símbolos")
    b.set_ylim(1e-7, 0.2)
    b.set_xlabel(r"$E_b/N_0$ (dB)")
    b.set_ylabel("BER")
    b.legend(loc="lower left")
    guardar(fig, "bpsk")


@grafica
def qpsk():
    eb = np.linspace(0, 11, 200)
    x, y = sim("qpsk")
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(eb, C.ber_bpsk(eb), "k", label=r"BER $= Q(\sqrt{2E_b/N_0})$")
    a.semilogy(eb, C.ser_qpsk(eb), "--", color=G1, label="probabilidad de error de símbolo")
    a.semilogy(x, y, "ko", ms=3, mfc="white", label="BER de los modelos de 46a y 46b")
    a.set_ylim(1e-7, 0.3)
    a.set_xlabel(r"$E_b/N_0$ (dB)")
    a.legend(loc="lower left")
    guardar(fig, "qpsk")


@grafica
def energia():
    fig, (a, b) = panel()
    for m, est in ((16, "s"), (4, "o")):
        ma = int(math.isqrt(m))
        niv = np.arange(-(ma - 1), ma, 2)
        for i in niv:
            a.plot(niv, [i] * ma, "k" + est, ms=4 if m == 16 else 2.5, mfc="white" if m == 16 else "k")
    a.set_aspect("equal")
    a.set_xticks([-3, -1, 1, 3])
    a.set_yticks([-3, -1, 1, 3])
    a.set_title("16-QAM (□) y QPSK (●)")
    ms = np.array([4, 16, 64, 256])
    med = [2 * np.mean(np.arange(-(int(math.isqrt(m)) - 1), int(math.isqrt(m)), 2) ** 2) for m in ms]
    mm = np.linspace(4, 256, 200)
    b.loglog(mm, (mm - 1) * 4 / 6, "k", label="(M − 1)d²/6")
    b.loglog(ms, med, "ko", ms=3, mfc="white", label="media de los puntos")
    b.set_xlabel("M")
    b.set_ylabel(r"$E_s$ con d = 2")
    b.legend()
    guardar(fig, "energia")


@grafica
def qam():
    eb = np.linspace(0, 20, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for m, est in ((4, "-"), (16, "--"), (64, "-.")):
        a.semilogy(eb, C.ber_qam(eb, m), est, color="k", label=f"{m}-QAM")
    x, y = sim("qam16")
    a.semilogy(x, y, "ko", ms=3, mfc="white", label="16-QAM, modelos bit a bit")
    a.axhline(1e-5, color=G2, lw=0.5)
    a.set_ylim(1e-7, 0.3)
    a.set_xlabel(r"$E_b/N_0$ (dB)")
    a.set_ylabel("BER")
    a.legend(loc="lower left", ncol=2)
    guardar(fig, "qam")


@grafica
def fsk():
    dft = np.linspace(0, 2.2, 500)
    fig, (a, b) = panel()
    a.plot(dft, C.rho_fsk(dft), "k")
    a.axhline(0, color=G2, lw=0.5)
    for k in (0.5, 1, 1.5, 2):
        a.plot(k, 0, "ko", ms=2.5, mfc="white")
    a.annotate("MSK: ΔfT = ½", (0.5, 0), xytext=(0.75, 0.55), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("Δf·T")
    a.set_ylabel("ρ")
    eb = np.linspace(0, 14, 200)
    x, y = sim("fsk")
    b.semilogy(eb, C.ber_bpsk(eb), "--", color=G1, label="BPSK")
    b.semilogy(eb, C.ber_fsk(eb), "k", label="FSK, ρ = 0")
    b.semilogy(x, y, "ko", ms=3, mfc="white", label="simulación")
    b.set_ylim(1e-7, 0.3)
    b.set_xlabel(r"$E_b/N_0$ (dB)")
    b.legend(loc="lower left", fontsize=7)
    guardar(fig, "fsk")


@grafica
def snr():
    eb = np.linspace(0, 20, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for eta, est in ((0.5, ":"), (1.48, "-"), (2.96, "--"), (4.44, "-.")):
        a.plot(eb, eb + 10 * np.log10(eta), est, color="k", label=r"$R_b/B$ = " + coma(eta))
    a.plot(eb, eb, color=G2, lw=0.5)
    a.set_xlabel(r"$E_b/N_0$ (dB)")
    a.set_ylabel("SNR en la banda B (dB)")
    a.legend(ncol=2, loc="upper left")
    guardar(fig, "snr")


@grafica
def nyquist():
    f = np.linspace(-2, 2, 800)
    b = C.MOD.BETA
    fig, (a, c) = panel()
    for k, est in ((-1, "--"), (0, "-"), (1, "--")):
        a.plot(f, C.rc_frec(f - k, b), est, color=G1 if k else "k")
    a.plot(f, sum(C.rc_frec(f - k, b) for k in range(-3, 4)), color="k", lw=1.4)
    a.set_xlabel("f·T")
    a.set_ylabel("P(f − k/T) / T")
    a.set_ylim(0, 1.3)
    a.text(-1.9, 1.12, "suma = T")
    t = np.linspace(-4, 4, 800)
    for k in (-1, 0, 1, 2):
        c.plot(t, np.sinc(t - k), color="k" if k == 0 else G2)
    c.plot(np.arange(-4, 5), np.arange(-4, 5) == 0, "ko", ms=2.5)
    c.axhline(0, color=G2, lw=0.5)
    c.set_xlabel("t / T")
    c.set_title("pulsos sinc: p(nT) = δₙ")
    guardar(fig, "nyquist")


@grafica
def rc_frec():
    f = np.linspace(0, 1.1, 400)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for b, est in ((0, ":"), (0.35, "-"), (1, "--")):
        a.plot(f, C.rc_frec(f, b), est, color="k", label=f"β = {coma(b)}")
    a.axvline(0.5, color=G2, lw=0.5)
    a.plot(0.5, 0.5, "ko", ms=3, mfc="white")
    a.text(0.52, 0.55, "P(1/2T) = T/2: simetría impar")
    a.set_xlabel("f·T")
    a.set_ylabel("P(f) / T")
    a.legend()
    guardar(fig, "rc-frec")


@grafica
def rc_tiempo():
    t = np.linspace(0, 8, 800)
    fig, (a, b) = panel()
    for be, est in ((0, ":"), (0.35, "-"), (1, "--")):
        a.plot(t, C.rc_tiempo(t, be), est, color="k", label=f"β = {coma(be)}")
    a.plot(np.arange(1, 9), np.zeros(8), "ko", ms=2.5, mfc="white")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("t / T")
    a.legend()
    tt = np.arange(1, 60) + 0.5
    for be, est in ((0, ":"), (0.35, "-")):
        b.loglog(tt, np.abs(C.rc_tiempo(tt, be)), est, color="k", label=f"β = {coma(be)}")
    b.loglog(tt, 1 / (np.pi * tt), color=G2, lw=0.5)
    b.loglog(tt, 1 / (np.pi * tt) / (2 * 0.35 * tt) ** 2, color=G2, lw=0.5)
    b.text(2, 0.004, "1/t³")
    b.text(12, 0.03, "1/t")
    b.set_xlabel("t / T (centros entre muestras)")
    b.set_ylabel("|p(t)|")
    guardar(fig, "rc-tiempo")


@grafica
def rrc():
    t = np.linspace(-4, 4, 801)
    b = C.MOD.BETA
    h = C.MOD.rrc(t)
    fig, (a, c) = panel()
    a.plot(t, h / h.max(), "k", label="raíz (RRC)")
    a.plot(t, C.rc_tiempo(t, b), "--", color=G1, label="coseno alzado")
    k = np.arange(-4, 5)
    a.plot(k, C.MOD.rrc(k) / h.max(), "ko", ms=2.5)
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("t / T")
    a.legend(loc="upper left", fontsize=7)
    f = np.linspace(0, 1, 400)
    c.plot(f, np.sqrt(C.rc_frec(f, b)), "k", label="|G(f)| = √P(f)")
    c.plot(f, C.rc_frec(f, b), "--", color=G1, label="P(f)")
    c.set_xlabel("f·T")
    c.legend()
    guardar(fig, "rrc")


@grafica
def eficiencia():
    be = np.linspace(0, 1, 100)
    fig, (a, b) = panel()
    for m, est in ((2, ":"), (4, "-"), (16, "--"), (64, "-.")):
        a.plot(be, math.log2(m) / (1 + be), est, color="k", label=f"M = {m}")
    a.axvline(C.MOD.BETA, color=G2, lw=0.5)
    a.set_xlabel("β")
    a.set_ylabel("η (bit/s/Hz)")
    a.legend(ncol=2, fontsize=7)
    eta = np.linspace(0.05, 7, 200)
    b.plot(10 * np.log10((2 ** eta - 1) / eta), eta, "k", label="Shannon")
    for m in (2, 4, 16, 64):
        f = (lambda x, m=m: C.ber_bpsk(x)) if m <= 4 else (lambda x, m=m: C.ber_qam(x, m))
        b.plot(C.ebn0_para(f), math.log2(m) / (1 + C.MOD.BETA), "ko", ms=3, mfc="white")
        b.text(C.ebn0_para(f) + 0.4, math.log2(m) / (1 + C.MOD.BETA) - 0.2, f"M = {m}", fontsize=7)
    b.set_xlabel(r"$E_b/N_0$ (dB) para BER $10^{-5}$")
    b.set_ylabel("η (bit/s/Hz)")
    b.set_xlim(-2, 22)
    b.legend(loc="upper left")
    guardar(fig, "eficiencia")


@grafica
def evm():
    n = np.arange(9, 90, 4)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot((n - 1) / C.MOD.L, [C.isi_truncado(k) for k in n], "k.-", ms=3, label="ISI del RRC truncado (coma flotante)")
    e, _ = C.evm_modelo()
    a.plot((C.MOD.N - 1) / C.MOD.L, e, "ks", ms=4, mfc="white", label="EVM de los modelos de 46a y 46b")
    a.set_xlabel("largo del filtro (símbolos)")
    a.set_ylabel("ISI / señal (dB)")
    a.legend(loc="upper right", fontsize=7)
    guardar(fig, "evm")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
