"""Gráficas pequeñas del capítulo 47: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos de hdl/47a-costas, hdl/47b-gardner, hdl/47c-agc y soluciones/47-e9-agc-log (a través de calculos/cap47.py).
Salida: png/47-g-<nombre>.png.   Uso: python figuras/47_graficas.py [nombre ...]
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

from calculos import cap47 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
PI = math.pi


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
        if a.get_xscale() == "linear" and not getattr(a, "_pi", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"47-g-{nombre}.png", dpi=300)
    plt.close(fig)


def ejes_pi(a, paso=PI / 2, tope=PI):
    t = np.arange(-tope, tope + 1e-9, paso)
    nombres = {0: "0", 1: "π/2", 2: "π", -1: "−π/2", -2: "−π", 0.5: "π/4", -0.5: "−π/4"}
    a._pi = True
    a.set_xticks(t)
    a.set_xticklabels([nombres.get(round(v / (PI / 2), 1), coma(round(v, 2))) for v in t])


# ---------------------------------------------------------------- PLL
@grafica
def detector():
    f = np.linspace(-PI, PI, 400)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.5, 1]})
    a.plot(f, np.sin(f), "k", label=r"$e/K_d$ = sen φ")
    a.plot(f, f, ls="--", color=G1, label="aproximación lineal φ")
    a.fill_between(f, -1.2, 1.2, where=np.abs(f) < 0.5, color="0.9")
    a.set_ylim(-1.2, 1.2)
    a.set_xlabel("error de fase φ (rad)")
    a.set_ylabel("salida del detector")
    ejes_pi(a)
    a.legend(loc="upper left")
    g = np.linspace(0.001, 1.2, 100)
    b.plot(g, 100 * (g - np.sin(g)) / np.sin(g), "k")
    b.axvline(0.5, color=G2, lw=0.6)
    b.set_xlabel("|φ| (rad)")
    b.set_ylabel("error de la recta (%)")
    guardar(fig, "detector")


@grafica
def lazo_cerrado():
    fig, (a, b) = panel(2)
    f = np.logspace(-4, np.log10(0.5), 400)
    zz = np.exp(2j * PI * f)
    for blt, est in ((0.005, ":"), (0.01, "-"), (0.02, "--")):
        aa, bb = C.diseno(blt, 1 / math.sqrt(2))
        H = ((aa + bb) / zz - aa / zz ** 2) / (1 - (2 - aa - bb) / zz + (1 - aa) / zz ** 2)
        a.semilogx(f, 20 * np.log10(np.abs(H)), "k", ls=est, label=f"$B_LT$ = {coma(blt)}")
        h = C.h_ideal(aa, bb, 300)
        b.plot(np.cumsum(h), "k", ls=est)
    a.set_ylim(-30, 6)
    a.set_xlabel(r"$f/f_s$")
    a.set_ylabel("|H| (dB)")
    a.legend(loc="lower left")
    b.axhline(1, color=G2, lw=0.6)
    b.set_xlabel("n (muestras)")
    b.set_ylabel("θ̂ ante un escalón")
    guardar(fig, "lazo-cerrado")


@grafica
def equivalencia():
    fig, (a, b) = panel(2)
    wn = 0.05
    t = np.linspace(0, 2 * PI, 300)
    a.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    marcas = {0.3: "o", 0.707: "s", 1.5: "^"}
    for z, m in marcas.items():
        aa, bb = 2 * z * wn, wn ** 2
        p = np.roots([1, -(2 - aa - bb), 1 - aa])
        a.plot(p.real, p.imag, m, ms=3.5, color="k", mfc="white" if z == 1.5 else "k", label=f"ζ = {coma(z)}")
        h = C.h_ideal(aa, bb, 200)
        b.plot(np.cumsum(h), "k", ls={0.3: "-", 0.707: "--", 1.5: ":"}[z], label=f"ζ = {coma(z)}")
    a.set_xlim(0.8, 1.02)
    a.set_ylim(-0.08, 0.08)
    a.set_aspect("equal")
    a.set_xlabel("Re z")
    a.set_ylabel("Im z")
    a.legend(loc="lower left", fontsize=7, handletextpad=0.2)
    b.axhline(1, color=G2, lw=0.6)
    b.set_xlabel(r"n (muestras), $\omega_n T$ = 0,05")
    b.set_ylabel("θ̂ ante un escalón")
    b.legend(loc="lower right")
    guardar(fig, "equivalencia")


@grafica
def error_frecuencia():
    a1, b1 = C.ab_47a()
    n = 600
    dw = 0.01
    th = dw * np.arange(n)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for bb, est, nom in ((b1, "-", "tipo 2 (PI)"), (0.0, "--", "tipo 1 (solo P)")):
        T = C.h_47a(a1, bb, n, entrada=th)
        err = th[4:n - 1] - T[:n - 5]      # φ_y[k] = θ[k−1] − Θ[k−5], el error que ve el detector
        a.plot(err, "k", ls=est, label=nom)
    a.axhline(dw / a1, color=G1, lw=0.6, ls=":")
    a.text(n * 0.6, dw / a1 * 1.04, "Δω/a: tipo 1", color=G1)
    a.axhline(0, color=G2, lw=0.6)
    a.set_xlabel("n (muestras)")
    a.set_ylabel("error de fase (rad)")
    a.legend(loc="center right")
    guardar(fig, "error-frecuencia")


@grafica
def ancho_ruido():
    fig, (a, b) = panel(2)
    x = np.linspace(0, 4, 800)          # f / f_n
    for z, est in ((0.5, "--"), (1 / math.sqrt(2), "-"), (2.0, ":")):
        s = 1j * x
        H = (2 * z * s + 1) / (s ** 2 + 2 * z * s + 1)
        h2 = np.abs(H) ** 2
        a.plot(x, h2, "k", ls=est, label=f"ζ = {coma(round(z, 2))}")
        if est == "-":
            a.fill_between(x, 0, h2, color="0.85")
            ancho = PI * (z + 1 / (4 * z))   # ∫|H|² d(ω/ω_n) = 2π·B_L/ω_n: rectángulo de la misma área
            a.add_patch(plt.Rectangle((0, 0), ancho, 1, fill=False, ls="-", ec=G1, lw=0.8))
    a.set_xlabel(r"$\omega/\omega_n$")
    a.set_ylabel("|H|²")
    a.legend(loc="upper right")
    z = np.linspace(0.2, 2.5, 200)
    b.plot(z, z + 1 / (4 * z), "k")
    b.plot(0.5, 1.0, "o", ms=3, color="k")
    b.annotate("mínimo: ζ = ½", (0.5, 1.0), xytext=(0.9, 1.9), arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.set_xlabel("ζ")
    b.set_ylabel(r"$2B_L/\omega_n$")
    guardar(fig, "ancho-ruido")


@grafica
def ancho_discreto():
    fig, (a, b) = panel(2)
    aa, bb = C.ab_47a()
    h = C.h_ideal(aa, bb, 400)
    a.bar(np.arange(400), h ** 2, width=1.0, color="k")
    a.set_xlim(0, 400)
    a.set_xlabel("n (muestras)")
    a.set_ylabel("h[n]²")
    a.text(150, 0.8 * (h ** 2).max(), f"½ Σ h² = {coma(round(0.5 * np.sum(h ** 2), 4))}")
    wns = np.linspace(0.005, 0.4, 60)
    an, di = [], []
    for wn in wns:
        a2, b2 = 2 * 0.707 * wn, wn ** 2
        an.append(wn / 2 * (0.707 + 1 / (4 * 0.707)))
        di.append(0.5 * np.sum(C.h_ideal(a2, b2, 3000) ** 2))
    b.plot(wns, an, "k--", label="analógico")
    b.plot(wns, di, "k", label="½ Σ h² (exacto)")
    b.set_xlabel(r"$\omega_n T$ (ζ = 0,707)")
    b.set_ylabel(r"$B_L T$")
    b.legend(loc="upper left")
    guardar(fig, "ancho-discreto")


@grafica
def jitter():
    n = 24000
    sigma = C.AMP / math.sqrt(2 * 10 ** 2)
    xi, xq, _ = C.COSTAS.senal(n, 0.0, 0.0, ruido=sigma, semilla=11)
    c = C.COSTAS.Costas()
    th = np.empty(n)
    for k in range(n):
        c.paso(xi[k], xq[k])
        th[k] = C.fase_nco(c)
    th = (th[3000:] + PI / 2) % PI - PI / 2
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.4, 1]})
    a.plot(np.degrees(th[:3000]), "k", lw=0.5)
    a.set_xlabel("n (muestras)")
    a.set_ylabel("θ̂ − θ (grados)")
    blt = 0.5 * np.sum(C.h_47a(*C.ab_47a()) ** 2)
    s = math.sqrt(blt / 100)
    b.hist(th, bins=50, density=True, color="0.6")
    x = np.linspace(-4 * s, 4 * s, 200)
    b.plot(x, np.exp(-x ** 2 / (2 * s ** 2)) / (s * math.sqrt(2 * PI)), "k")
    b.set_xlabel(r"θ̂ − θ (rad), $E_s/N_0$ = 20 dB")
    b.set_yticks([])
    guardar(fig, "jitter")


# ---------------------------------------------------------------- Costas
@grafica
def costas_bpsk():
    f = np.linspace(-PI, PI, 400)
    fm = np.linspace(-PI, PI, 25)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(f, 0.5 * np.sin(2 * f), "k--", label="I·Q / A²")
    a.plot(f, np.sin(f) * np.sign(np.cos(f)), "k", label="signo(I)·Q / A")
    a.plot(fm, C.s_costas(fm, 0) / C.AMP, "o", ms=2.5, color="k", mfc="white", label="modelo de 47a")
    for x in (-PI, 0, PI):
        a.plot(x, 0, "s", ms=4, color="k")
    a.axhline(0, color=G2, lw=0.6)
    a.set_xlabel("error de fase φ (rad)")
    a.set_ylabel("media de e")
    ejes_pi(a)
    a.legend(loc="upper left", ncol=3)
    a.set_ylim(-1.2, 1.5)
    guardar(fig, "costas-bpsk")


@grafica
def costas_qpsk():
    f = np.linspace(-PI, PI, 800)
    fm = np.linspace(-PI, PI, 33)
    r = np.mod(f + PI / 4, PI / 2) - PI / 4
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(f, 2 / math.sqrt(2) * np.sin(r), "k", label="teoría: √2·A·sen(φ − kπ/2)")
    a.plot(fm, C.s_costas(fm, 1) / C.AMP, "o", ms=2.5, color="k", mfc="white", label="modelo de 47a")
    for k in range(-2, 3):
        a.plot(k * PI / 2, 0, "s", ms=4, color="k")
    a.axhline(0, color=G2, lw=0.6)
    a.set_xlabel("error de fase φ (rad)")
    a.set_ylabel("media de e / A")
    ejes_pi(a)
    a.set_ylim(-1.3, 1.6)
    a.legend(loc="upper left", ncol=2)
    guardar(fig, "costas-qpsk")


@grafica
def ambiguedad():
    f0, fin = C.ambiguedad()
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.4, 1]})
    a.plot(np.degrees(f0), np.degrees(fin), "o", ms=3, color="k")
    for k in range(-2, 3):
        a.axhline(90 * k, color=G2, lw=0.5)
    a.set_xlabel("fase inicial de la portadora (grados)")
    a.set_ylabel("θ̂ − θ al enganchar (grados)")
    a.set_yticks([-180, -90, 0, 90, 180])
    s = (np.array([1, 1, -1, -1]) + 1j * np.array([1, -1, 1, -1])) / math.sqrt(2)
    r = s * np.exp(1j * 0.4)
    b.plot(r.real, r.imag, "o", ms=4, color="k", label="x")
    r4 = r ** 4
    b.plot(r4.real, r4.imag, "*", ms=7, color=G1, label="x⁴")
    t = np.linspace(0, 2 * PI, 100)
    b.plot(np.cos(t), np.sin(t), color=G2, lw=0.5)
    b.set_aspect("equal")
    b.set_xlim(-1.3, 1.3)
    b.set_ylim(-1.3, 1.3)
    b.legend(loc="upper right", fontsize=7, handletextpad=0.1)
    guardar(fig, "ambiguedad")


# ---------------------------------------------------------------- Gardner
@grafica
def gardner():
    a_ = np.array([1, 1, -1, 1, -1, -1, 1, -1, 1, 1])
    t = np.linspace(1.5, 5.5, 500)
    y = sum(a_[j] * C.g_rc(t - j, 0.5) for j in range(len(a_)))
    fig, axs = panel(2, sharey=True)
    for a, tau, tit in ((axs[0], 0.0, "a tiempo: y(k−½) = 0, e = 0"), (axs[1], 0.25, "tarde ¼ de símbolo: e > 0")):
        a.plot(t, y, color=G1)
        for d, m in ((-1, "o"), (-0.5, "s"), (0, "o")):
            tk = 4 + d + tau
            yk = sum(a_[j] * C.g_rc(tk - j, 0.5) for j in range(len(a_)))
            a.plot(tk, yk, m, ms=4, color="k", mfc="white" if m == "s" else "k")
            a.vlines(tk, 0, yk, color="k", lw=0.5)
        a.axhline(0, color=G2, lw=0.5)
        a.set_title(tit, fontsize=7)
        a.set_xlabel("t / T  (círculos: k−1 y k; cuadrado: k−½)")
    axs[0].set_ylabel("y(t)")
    guardar(fig, "gardner")


@grafica
def curva_s():
    t = np.linspace(-0.5, 0.5, 300)
    tm, sm = C.s_gardner_medida(0.5)
    s = C.s_gardner(t, 0.5)
    k = C.s_gardner(np.array([1e-4]), 0.5)[0] / 1e-4
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(t, s, "k", label="teoría, α = 0,5")
    a.plot(tm, sm, "o", ms=3, color="k", mfc="white", label="modelo de 47b (lazo abierto)")
    tt = np.linspace(-0.15, 0.15, 10)
    a.plot(tt, k * tt, color=G1, ls="--", label=f"tangente: pendiente {coma(round(k, 2))}")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("error de temporización τ / T")
    a.set_ylabel("S(τ) = E[e] / A²")
    a.legend(loc="upper left")
    guardar(fig, "curva-s")


@grafica
def farrow():
    mus, ep = C.error_interpolacion()
    _, el = C.error_interpolacion(lineal=True)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.2]})
    x = np.array([-1, 0, 1, 2])
    xs = np.array([0.2, 0.9, 0.6, -0.4])
    m = np.linspace(0, 1, 50)
    a.plot(x, xs, "o", ms=3.5, color="k")
    a.plot(m, C.farrow(xs, m), "k", label="parabólico")
    a.plot(m, C.farrow(xs, m, lineal=True), "--", color=G1, label="lineal")
    a.set_xlabel("muestra (μ entre 0 y 1)")
    a.legend(loc="lower left")
    b.plot(mus, 20 * np.log10(np.maximum(ep, 1e-6)), "k", label="parabólico (α = ½)")
    b.plot(mus, 20 * np.log10(np.maximum(el, 1e-6)), "k--", label="lineal")
    b.set_xlabel("μ")
    b.set_ylabel("error eficaz (dB)")
    b.set_ylim(-45, -10)
    b.legend(loc="lower center")
    guardar(fig, "farrow")


@grafica
def contador():
    w = 0.47
    n = 26
    eta = np.empty(n)
    e = 0.9
    stb, mus = [], []
    for k in range(n):
        eta[k] = e
        if e < w:
            stb.append(k)
            mus.append(e / w)
        e = (e - w) % 1
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.step(np.arange(n), eta, where="post", color="k")
    a.plot(np.arange(n), eta, "o", ms=2.5, color="k")
    a.axhline(w, color=G2, lw=0.6, ls="--")
    a.text(n - 0.5, w + 0.03, "w", ha="right")
    for k in stb:
        a.annotate("", (k, -0.12), (k, -0.02), arrowprops={"arrowstyle": "<-", "lw": 0.6})
    for j in (0, 4, 8):
        a.text(stb[j], -0.32, f"μ = {coma(round(mus[j], 2))}", ha="center", fontsize=7)
    a.set_ylim(-0.4, 1.05)
    a.set_xlabel("n (muestras); flecha = aviso de símbolo")
    a.set_ylabel("η[n]")
    guardar(fig, "contador")


# ---------------------------------------------------------------- AGC
@grafica
def agc_lineal():
    fig, (a, b) = panel(2)
    n = np.arange(40)
    for mua, est in ((0.1, "-"), (0.5, "--"), (1.5, ":")):
        a.plot(n, (1 - mua) ** n, "k", ls=est, marker="o" if mua == 1.5 else None, ms=2,
               label=f"μa = {coma(mua)}")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("n (muestras)")
    a.set_ylabel("(g − g*)/(g₀ − g*)")
    a.legend(loc="upper right")
    m = np.linspace(0.001, 2.2, 300)
    for D, est in ((0, "-"), (2, "--")):
        r = []
        for mm in m:
            p = np.zeros(D + 2)
            p[0], p[1] = 1, -1
            p[-1] += mm
            r.append(np.max(np.abs(np.roots(p))))
        b.plot(m, r, "k", ls=est, label=f"{D} ciclos de retardo extra")
    b.axhline(1, color=G2, lw=0.6)
    b.set_xlabel("μa")
    b.set_ylabel("|polo| máximo")
    b.set_ylim(0, 2.1)
    b.legend(loc="upper left")
    guardar(fig, "agc-lineal")


@grafica
def agc_log():
    fig, (a, b) = panel(2, sharey=True)
    for nivel, est in ((100, "-"), (300, "--"), (1000, ":")):
        for ax, log in ((a, False), (b, True)):
            x, y, g = C.agc_respuesta([round(1.25 * nivel), nivel], n=1600, log=log)
            gg = g[800:1600].astype(float)
            gg = np.convolve(gg, np.ones(32) / 32, "valid")      # media móvil: quita el rizado del tono
            rel = np.log(gg / gg[-100:].mean())
            ax.plot(rel / abs(rel[0]) if rel[0] else rel, "k", ls=est, label=f"nivel {nivel}")
    a.set_title("lineal (47c)", fontsize=7)
    b.set_title("multiplicativo (ejercicio 9)", fontsize=7)
    for ax in (a, b):
        ax.axhline(0, color=G2, lw=0.5)
        ax.set_xlabel("n tras el salto")
    a.set_ylabel("ln(g/g*) relativo")
    b.legend(loc="lower right")
    guardar(fig, "agc-log")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
