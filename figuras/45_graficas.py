"""Gráficas pequeñas del capítulo 45: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap45.py, que importa los modelos de hdl/45a-am, hdl/45b-fm y de las soluciones 45-e9 y 45-e10.
Salida: png/45-g-<nombre>.png.   Uso: python figuras/45_graficas.py [nombre ...]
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
from scipy import special  # noqa: E402

from calculos import cap45 as C  # noqa: E402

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
    fig.savefig(PNG / f"45-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- AM
@grafica
def am():
    t = np.linspace(0, 2, 2000)
    x = np.cos(2 * np.pi * t)
    fig, axs = panel(2)
    for a, m in zip(axs, (0.5, 1.2)):
        env = 1 + m * x
        a.plot(t, env * np.cos(2 * np.pi * 20 * t), color=G2, lw=0.5)
        a.plot(t, np.abs(env), color="k", label="|A(1 + m·x)|")
        a.plot(t, env, color="k", ls=":", lw=0.8, label="A(1 + m·x)")
        a.set_title(f"m = {coma(m)}", fontsize=7)
        a.set_xlabel("t · fₘ")
        a.set_ylim(-2.4, 2.4)
    axs[0].set_ylabel("s(t) / A")
    axs[1].legend(loc="lower left", fontsize=7)
    guardar(fig, "am")


@grafica
def iq():
    n = np.arange(0, 240)
    env = 1 + 0.5 * np.cos(2 * np.pi * n / 120)
    th = 2 * np.pi * 300 / 48000 * n + 0.7
    i, q = env * np.cos(th), env * np.sin(th)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [2, 1]})
    a.plot(n, i, color=G1, lw=0.7, label="I")
    a.plot(n, q, color=G2, lw=0.7, label="Q")
    a.plot(n, np.hypot(i, q), color="k", label="√(I² + Q²)")
    a.set_xlabel("n (muestras)")
    a.legend(loc="lower left", ncol=3, fontsize=7)
    a.set_ylim(-1.9, 1.9)
    b.plot(i, q, color="k", lw=0.5)
    b.set_aspect("equal")
    b.set_xlabel("I")
    b.set_ylabel("Q")
    guardar(fig, "iq")


@grafica
def alfabeta():
    th = np.linspace(0, np.pi / 4, 300)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    for (nom, (al, be)), ls in zip(C.APROX.items(), ("-", "--", ":")):
        a.plot(np.degrees(th), 100 * (C.razon(th, al, be) - 1), color="k", ls=ls, label=nom)
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("θ (grados)")
    a.set_ylabel("error (%)")
    a.legend(fontsize=7, loc="upper left")
    t = np.linspace(0, np.pi / 2, 100)
    b.plot(np.cos(t), np.sin(t), color="k", label="|z| = 1")
    for (al, be), ls in zip(C.APROX.values(), ("-", "--", ":")):
        r = 1 / C.razon(t, al, be)
        b.plot(r * np.cos(t), r * np.sin(t), color=G1, ls=ls, lw=0.7)
    b.set_aspect("equal")
    b.set_xlabel("I")
    b.set_ylabel("Q")
    guardar(fig, "alfabeta")


@grafica
def eta():
    m = np.linspace(0, 1, 200)
    fig, (a, b) = panel(2)
    for px, ls, nom in ((0.5, "-", "tono, Pₓ = ½"), (0.1, "--", "voz, Pₓ ≈ 0,1")):
        a.plot(m, C.eta(m, px), color="k", ls=ls, label=nom)
    a.plot([1], [C.eta(1.0)], "o", color="k", ms=3)
    a.annotate("⅓", (1, C.eta(1.0)), xytext=(0.8, 0.3))
    a.set_xlabel("índice m")
    a.set_ylabel("η")
    a.legend(fontsize=7)
    f = np.linspace(-1.5, 1.5, 7)
    b.bar([0], [1], width=0.08, color="k")
    b.bar([-1, 1], [0.25, 0.25], width=0.08, color=G1)
    b.set_xticks([-1, 0, 1])
    b.set_xticklabels([r"$f_c - f_m$", r"$f_c$", r"$f_c + f_m$"])
    b.set_ylabel("potencia (m = 1)")
    b.set_xlim(f[0], f[-1])
    guardar(fig, "eta")


# ---------------------------------------------------------------- FM
@grafica
def fm_integral():
    t = np.linspace(0, 2, 1000)
    x = np.where((t % 1) < 0.5, 1.0, -0.4)
    fase = np.cumsum(x) * (t[1] - t[0])
    fig, (a, b) = panel(2)
    a.plot(t, x, color="k")
    a.fill_between(t, 0, x, where=t <= 1.3, color=G2, step=None)
    a.axhline(0, color=G1, lw=0.5)
    a.set_xlabel("t")
    a.set_ylabel("x(t)")
    a.set_title("área hasta t = 1,3", fontsize=7)
    b.plot(t, fase, color="k")
    b.plot([1.3], [np.interp(1.3, t, fase)], "o", color="k", ms=3)
    b.set_xlabel("t")
    b.set_ylabel(r"$\varphi(t) / (2\pi k_f)$")
    guardar(fig, "fm-integral")


@grafica
def bessel():
    fig, axs = panel(2, sharey=True)
    for a, beta in zip(axs, (1, 5)):
        n = np.arange(-9, 10)
        p = special.jv(n, beta) ** 2
        dentro = np.abs(n) <= beta + 1
        a.bar(n[dentro], p[dentro], color="k", width=0.6)
        a.bar(n[~dentro], p[~dentro], color=G2, width=0.6)
        a.set_title(f"β = {beta}", fontsize=7)
        a.set_xlabel(r"n (raya en $f_c + n f_m$)")
    axs[0].set_ylabel("J²ₙ(β)")
    guardar(fig, "bessel")


@grafica
def carson():
    beta = np.linspace(0.1, 10, 300)
    fr = [C.fraccion_carson(b) for b in beta]
    fig, (a, b) = panel(2)
    a.plot(beta, 100 * np.array(fr), color="k")
    a.axhline(98, color=G1, ls="--", lw=0.6)
    a.text(6, 97.3, "98 %", fontsize=7)
    a.set_xlabel("β")
    a.set_ylabel("potencia en la banda (%)")
    a.set_ylim(90, 100.3)
    b.plot(beta, 2 * (beta + 1), color="k", label="Carson 2(β + 1)")
    b.plot(beta, 2 * beta, color=G1, ls="--", label="2β (solo Δf)")
    b.set_xlabel("β")
    b.set_ylabel("B / fₘ")
    b.legend(fontsize=7)
    guardar(fig, "carson")


@grafica
def atan():
    n = np.arange(60)
    fs, desv = 240e3, 75e3
    f = desv * np.sin(2 * np.pi * n / 60)
    ph = np.cumsum(2 * np.pi * f / fs)
    fig, (a, b) = panel(2)
    a.plot(n, ph, color=G1, ls=":", label="φ desenrollada")
    a.plot(n, (ph + np.pi) % (2 * np.pi) - np.pi, color="k", label="φ mod 2π (CORDIC)")
    a.set_xlabel("n")
    a.set_ylabel("fase (rad)")
    a.legend(fontsize=7, loc="upper left")
    d = np.angle(np.exp(1j * np.diff(ph)))
    b.plot(n[1:], d * fs / (2 * np.pi) / 1e3, "o", ms=1.6, color="k", label="arg(z[n]·z*[n−1])")
    b.plot(n, f / 1e3, color=G1, lw=0.6, label="f instantánea")
    b.set_xlabel("n")
    b.set_ylabel("f (kHz)")
    b.legend(fontsize=7, loc="lower left")
    guardar(fig, "atan")


@grafica
def producto():
    dphi = np.linspace(0, np.pi, 300)
    fig, (a, b) = panel(2)
    a.plot(dphi, dphi, color=G1, ls="--", label="Δφ (arcotangente)")
    a.plot(dphi, np.sin(dphi), color="k", label="sen Δφ (producto)")
    d75 = 2 * np.pi * 75e3 / 240e3
    a.axvline(d75, color=G1, lw=0.5)
    a.text(d75 + 0.05, 0.2, "75 kHz a\n240 kS/s", fontsize=7)
    a.set_xlabel("Δφ (rad)")
    a.legend(fontsize=7, loc="upper left")
    f = np.linspace(1e3, 120e3, 300)
    for fs, ls in ((240e3, "-"), (960e3, "--")):
        dp = 2 * np.pi * f / fs
        b.semilogy(f / 1e3, 100 * (1 - np.sin(dp) / dp), color="k", ls=ls, label=f"fₛ = {coma(fs / 1e3)} kS/s")
    b.set_xlabel("desviación (kHz)")
    b.set_xlim(0, 120)
    b.set_ylabel("error de ganancia (%)")
    b.legend(fontsize=7)
    guardar(fig, "producto")


@grafica
def snr_fm():
    w = 15e3
    f = np.linspace(-w, w, 300)
    fig, (a, b) = panel(2)
    a.fill_between(f / 1e3, 0, (f / w) ** 2, color=G2)
    a.plot(f / 1e3, (f / w) ** 2, color="k")
    a.text(0, 0.75, r"$\int_{-W}^{W} f^2 \frac{N_0}{2A^2} df$", ha="center", fontsize=8)
    a.set_xlabel("f (kHz), W = 15 kHz")
    a.set_ylabel("ruido de frecuencia ∝ f²")
    g = np.linspace(0, 45, 100)
    b.plot(g, g + 10 * np.log10(C.eta(1.0)), color=G1, ls="--", label="AM, m = 1")
    for beta, ls in ((2, "-."), (5, "-")):
        b.plot(g, g + 10 * np.log10(C.ganancia_fm(beta)), color="k", ls=ls, label=f"FM, β = {beta}")
    b.set_xlabel("γ = P/(N₀W) (dB)")
    b.set_ylabel("SNR de salida (dB)")
    b.legend(fontsize=7, loc="upper left")
    guardar(fig, "snr-fm")


@grafica
def clics():
    mc = C.montecarlo()
    rho = np.linspace(0, 10, 100)
    c = C.constante_clics(mc)
    fig, (a, b) = panel(2)
    a.semilogy(rho, np.exp(-10 ** (rho / 10)), color="k")
    a.set_xlabel("ρ, CNR (dB)")
    a.set_ylabel(r"P(|ruido| > A) = $e^{-\rho}$")
    b.semilogy(rho, c * mc["clics_b_hz"] * special.erfc(np.sqrt(10 ** (rho / 10))), color="k",
               label=f"c·B·erfc(√ρ), c = {coma(round(c, 3))}")
    b.semilogy(mc["clics_cnr_db"], mc["clics"], "o", ms=3, color="k", mfc="white", label="simulación")
    b.set_xlabel("ρ, CNR (dB)")
    b.set_ylabel("clics por segundo")
    b.legend(fontsize=7, loc="lower left")
    guardar(fig, "clics")


@grafica
def deenfasis():
    f = np.logspace(2, np.log10(15e3), 200)
    fig, (a, b) = panel(2)
    a.semilogx(f, 20 * np.log10(np.abs(1 / C.h_deenfasis(f))), color=G1, ls="--", label="preénfasis")
    a.semilogx(f, 20 * np.log10(np.abs(C.h_deenfasis(f))), color="k", label="deénfasis")
    a.axvline(C.F1, color=G2, lw=0.5)
    a.text(C.F1 * 1.1, 10, "f₁", fontsize=7)
    a.set_xlabel("f (Hz)")
    a.set_ylabel("dB")
    a.legend(fontsize=7, loc="lower left")
    t = np.linspace(0, 300, 300)
    b.plot(t, 1 - np.exp(-t / 50), color="k")
    b.axvline(50, color=G2, lw=0.5)
    b.axhline(1 - np.exp(-1), color=G2, lw=0.5)
    b.text(55, 0.3, "τ = RC = 50 µs: 63 %", fontsize=7)
    b.set_xlabel("t (µs)")
    b.set_ylabel("respuesta al escalón")
    guardar(fig, "deenfasis")


@grafica
def mejora():
    fl = np.linspace(0, 15e3, 200)
    fig, (a, b) = panel(2)
    sn = (fl / 15e3) ** 2
    a.fill_between(fl / 1e3, 0, sn, color=G2, label="∫ f² df: sin deénfasis")
    a.fill_between(fl / 1e3, 0, sn * np.abs(C.h_deenfasis(fl)) ** 2, color="k", label="∫ f²/(1 + (f/f₁)²) df")
    a.set_xlabel("f (kHz)")
    a.set_ylabel("densidad de ruido")
    a.legend(fontsize=7, loc="upper left")
    u = np.linspace(0.5, 10, 200)
    d = u ** 3 / (3 * (u - np.arctan(u)))
    b.plot(u, 10 * np.log10(d), color="k")
    for tau, mk in ((50e-6, "o"), (75e-6, "s")):
        uu = 15e3 * 2 * np.pi * tau
        b.plot([uu], [10 * np.log10(C.mejora_deenfasis(f1=1 / (2 * np.pi * tau)))], mk, ms=3, color="k",
               mfc="white", label=f"τ = {coma(tau * 1e6)} µs, W = 15 kHz")
    b.set_xlabel("W / f₁")
    b.set_ylabel("mejora D (dB)")
    b.legend(fontsize=7, loc="lower right")
    guardar(fig, "mejora")


@grafica
def deenfasis_digital():
    f = np.logspace(1, np.log10(120e3), 300)
    fig, (a, b) = panel(2)
    a.semilogx(f, 20 * np.log10(np.abs(C.h_deenfasis(f))), color=G1, ls="--", label="analógico, τ = 50 µs")
    a.semilogx(f, 20 * np.log10(np.abs(C.h_deenfasis_digital(f))), color="k", label="45b, α = 5240/2¹⁶")
    a.set_xlabel("f (Hz)")
    a.set_ylabel("dB")
    a.legend(fontsize=7, loc="lower left")
    fa = np.linspace(100, 15e3, 200)
    err = 20 * np.log10(np.abs(C.h_deenfasis_digital(fa)) / np.abs(C.h_deenfasis(fa)))
    b.plot(fa / 1e3, err, color="k")
    b.set_xlabel("f (kHz)")
    b.set_ylabel("digital − analógico (dB)")
    guardar(fig, "deenfasis-digital")


# ---------------------------------------------------------------- BLU
@grafica
def ssb():
    fig, axs = panel(3, sharey=True)
    f = np.linspace(-3, 3, 600)
    voz = np.clip(1 - np.abs(np.abs(f) - 1.2) / 0.8, 0, None) * (np.abs(f) > 0.3)
    axs[0].fill_between(f, 0, voz, color=G2)
    axs[0].set_title("x(t)", fontsize=7)
    sup = np.clip(1 - np.abs(f - 1.2) / 0.8, 0, None) * (f > 0.3)
    axs[1].fill_between(f, 0, sup, color="k")
    axs[1].set_title("x + j·x̂: solo f > 0", fontsize=7)
    axs[2].fill_between(f + 0, 0, np.clip(1 - np.abs(np.abs(f) - 2.2) / 0.8, 0, None) * (np.abs(f) > 1.3),
                        color="k")
    axs[2].set_title(r"BLS en $\pm f_c$", fontsize=7)
    for a in axs:
        a.set_xlabel("f")
        a.set_yticks([])
    guardar(fig, "ssb")


@grafica
def irr():
    ph = np.linspace(0.01, 5, 200)
    fig, (a, b) = panel(2)
    for g, ls in ((1.0, "-"), (1.01, "--"), (1.05, ":")):
        a.plot(ph, [C.irr_db(g, p) for p in ph], color="k", ls=ls, label=f"g = {coma(g)}")
    a.set_xlabel("error de fase (grados)")
    a.set_ylabel("IRR (dB)")
    a.set_ylim(15, 80)
    a.legend(fontsize=7)
    f = np.linspace(-2, 2, 400)
    buena = np.clip(1 - np.abs(f - 1) / 0.6, 0, None)
    a_img = 10 ** (-C.irr_db(1.01, 1.0) / 20)
    b.fill_between(f, 0, buena, color=G2, label="banda deseada")
    b.fill_between(f, 0, a_img * 20 * np.clip(1 - np.abs(f + 1) / 0.6, 0, None), color="k",
                   label="imagen (×20)")
    b.set_xlabel("f")
    b.set_yticks([])
    b.legend(fontsize=7)
    b.set_title("g = 1,01 y 1°", fontsize=7)
    guardar(fig, "irr")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
