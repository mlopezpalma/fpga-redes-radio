"""Gráficas pequeñas del capítulo 27: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del modelo
de hdl/27a-biquad y de SciPy (calculos/cap27.py).
Salida: png/27-g-<nombre>.png.   Uso: python figuras/27_graficas.py [nombre ...]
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
from scipy import signal  # noqa: E402

from calculos import cap27 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
FS = C.FS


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
    fig.savefig(PNG / f"27-g-{nombre}.png", dpi=300)
    plt.close(fig)


def circulo(a):
    t = np.linspace(0, 2 * np.pi, 300)
    a.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    a.axhline(0, color=G2, lw=0.4)
    a.axvline(0, color=G2, lw=0.4)
    a.set_aspect("equal")


# ---------------------------------------------------------------- ecuación en diferencias
@grafica
def diferencias():
    b, a = signal.butter(2, 2000, fs=FS)
    n = np.arange(60)
    imp = np.zeros(60)
    imp[0] = 1
    h = signal.lfilter(b, a, imp)
    fig, (p, q) = panel(2)
    p.semilogy(n, np.abs(h) + 1e-12, "k.", ms=2.5)
    p.set_ylim(1e-7, 1)
    p.set_xlabel("n")
    p.set_ylabel("|h[n]|")
    p.text(25, 1e-2, "nunca llega a cero:\nrespuesta infinita")
    hf = signal.firwin(5, 2000, fs=FS)
    w, H = signal.freqz(b, a, worN=2048, fs=FS)
    _, Hf = signal.freqz(hf, 1, worN=2048, fs=FS)
    q.plot(w / 1000, 20 * np.log10(np.abs(H) + 1e-9), "k", label="IIR de 2.º orden")
    q.plot(w / 1000, 20 * np.log10(np.abs(Hf) + 1e-9), "--", color=G1, label="FIR de 5 coef.")
    q.set_ylim(-60, 5)
    q.set_xlabel("f (kHz), fs = 48 kHz")
    q.set_ylabel("|H| (dB)")
    q.legend(loc="lower left")
    guardar(fig, "diferencias")


# ---------------------------------------------------------------- un polo
@grafica
def un_polo():
    n = np.arange(40)
    fig, (p, q) = panel(2)
    for a_, est in ((0.5, ":"), (0.9375, "-"), (1.0, "--"), (1.05, "-.")):
        p.plot(n, a_ ** n, est, color="k" if a_ != 0.5 else G1, label=f"a = {coma(a_)}")
    p.set_ylim(0, 3.2)
    p.set_xlabel("n")
    p.set_ylabel("h[n] = aⁿ")
    p.legend(loc="upper right", ncol=2, handlelength=1.5, columnspacing=0.8, fontsize=7)
    ys = C.SUAVE.suavizado([10000] * 80, 16, 4)
    q.step(np.arange(1, 81), ys, where="post", color="k", label="modelo de 27-e10, K = 4")
    q.axhline(10000 * (1 - math.exp(-1)), color=G1, ls=":", lw=0.7)
    q.axvline(16, color=G1, ls=":", lw=0.7)
    q.text(18, 3000, "63 % en n = 16 = 2ᴷ")
    q.set_xlabel("n")
    q.set_ylabel("y (LSB)")
    q.legend(loc="lower right", fontsize=7)
    guardar(fig, "un-polo")


# ---------------------------------------------------------------- el biquad
@grafica
def biquad():
    r, th = 0.9, math.pi / 4
    fig, (p, q) = panel(2, gridspec_kw={"width_ratios": [1, 1.7]})
    circulo(p)
    p.plot([r * math.cos(th)] * 2, [r * math.sin(th), -r * math.sin(th)], "kx", ms=5)
    p.plot([1, -1], [0, 0], "o", mfc="white", mec="k", ms=4)
    p.annotate("", (r * math.cos(th), r * math.sin(th)), (0, 0), arrowprops={"arrowstyle": "-", "lw": 0.6})
    p.text(0.05, 0.25, "r", fontsize=7)
    p.text(0.28, 0.06, "θ", fontsize=7)
    p.set_xlim(-1.3, 1.3)
    p.set_ylim(-1.3, 1.3)
    p.set_xticks([-1, 0, 1])
    p.set_yticks([-1, 0, 1])
    for rr, est in ((0.9, "-"), (0.97, "--")):
        b, a = [1 - rr, 0, -(1 - rr)], [1, -2 * rr * math.cos(th), rr * rr]
        w, H = signal.freqz(b, a, worN=2048)
        q.plot(w / np.pi, 20 * np.log10(np.abs(H) + 1e-9), est, color="k", label=f"r = {coma(rr)}")
    q.axvline(0.25, color=G1, ls=":", lw=0.7)
    q.set_ylim(-40, 5)
    q.set_xlabel("ω/π  (θ = π/4)")
    q.set_ylabel("|H| (dB)")
    q.legend(loc="lower center")
    guardar(fig, "biquad")


# ---------------------------------------------------------------- triángulo de estabilidad
@grafica
def triangulo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.fill([-2, 0, 2], [1, -1, 1], color="0.9")
    a.plot([-2, 0, 2, -2], [1, -1, 1, 1], "k", lw=0.8)
    x = np.linspace(-2, 2, 200)
    a.plot(x, x ** 2 / 4, "--", color=G1)
    a.text(0.45, 0.5, "polos complejos\nr² = a₂ < 1", ha="center")
    a.text(0, -0.35, "polos reales", ha="center")
    a.text(1.25, -0.4, "a₂ = a₁ − 1", ha="left")
    a.text(-1.25, -0.4, "a₂ = −a₁ − 1", ha="right")
    a.text(1.55, 0.45, "a₁² = 4a₂", color=G1)
    a.plot([-1.2], [0.9], "k.", ms=4)
    a.text(-1.28, 0.9, "(−1,2; 0,9) ", ha="right", va="center", fontsize=7)
    a.set_xlim(-2.6, 2.6)
    a.set_ylim(-1.15, 1.2)
    a.set_xlabel("a₁")
    a.set_ylabel("a₂")
    guardar(fig, "triangulo")


# ---------------------------------------------------------------- resonancia
@grafica
def resonancia():
    th = math.pi / 4
    fig, (p, q) = panel(2)
    for rr, est in ((0.9, ":"), (0.95, "--"), (0.99, "-")):
        b, a = [1 - rr, 0, -(1 - rr)], [1, -2 * rr * math.cos(th), rr * rr]
        w, H = signal.freqz(b, a, worN=1 << 15, fs=FS)
        m = np.abs(H) / np.max(np.abs(H))
        p.plot(w / 1000, 20 * np.log10(m + 1e-9), est, color="k", label=f"r = {coma(rr)}")
    p.axhline(-3, color=G1, lw=0.6)
    p.set_xlim(3, 9)
    p.set_ylim(-32, 1)
    p.set_xlabel("f (kHz)")
    p.set_ylabel("|H|/máx (dB)")
    p.legend(loc="lower left", fontsize=7, handlelength=1.5)
    unos = np.logspace(-3, -0.7, 12)
    medido = []
    for u in unos:
        rr = 1 - u
        b, a = [u, 0, -u], [1, -2 * rr * math.cos(th), rr * rr]
        w, H = signal.freqz(b, a, worN=1 << 18, fs=FS)
        m = np.abs(H) / np.max(np.abs(H))
        banda = w[m >= 1 / math.sqrt(2)]
        medido.append(banda[-1] - banda[0])
    q.loglog(unos, unos * FS / math.pi, color=G1, label="(1 − r)·fs/π")
    q.loglog(unos, medido, "k.", ms=3, label="medido en |H|")
    q.set_xlabel("1 − r")
    q.set_ylabel("ancho a −3 dB (Hz)")
    q.legend(loc="upper left")
    guardar(fig, "resonancia")


# ---------------------------------------------------------------- bilineal
@grafica
def bilineal():
    fd = np.linspace(0, 23.5, 300)
    fa = FS / math.pi * np.tan(math.pi * fd * 1000 / FS) / 1000
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(fd, fa, "k", label="analógica que cae en f digital")
    a.plot(fd, fd, ":", color=G1, label="sin deformación")
    f10 = FS / math.pi * math.tan(math.pi * 10000 / FS) / 1000
    a.plot([10, 10, 0], [0, f10, f10], "--", color=G1, lw=0.6)
    a.text(10.4, 4, f"10 kHz digitales\nvienen de {f10:.2f} kHz".replace(".", ","))
    a.set_ylim(0, 60)
    a.set_xlim(0, 24)
    a.set_xlabel("f digital (kHz), fs = 48 kHz")
    a.set_ylabel("f analógica (kHz)")
    a.legend(loc="upper left")
    guardar(fig, "bilineal")


# ---------------------------------------------------------------- ecualizador de pico
@grafica
def pico():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for g, est in ((12, "-"), (6, "--"), (-6, "--"), (-12, "-")):
        b, aa = C.pico(1000, g, 1.0)
        w, H = signal.freqz(b, aa, worN=np.logspace(1, math.log10(23000), 600), fs=FS)
        a.semilogx(w, 20 * np.log10(np.abs(H)), est, color="k" if abs(g) == 12 else G1)
        a.text(1000, g + (1 if g > 0 else -3), f"{g:+d} dB".replace("-", "−"), ha="center", fontsize=7)
    a.set_ylim(-16, 16)
    a.set_xlabel("f (Hz)")
    a.set_ylabel("|H| (dB)")
    a.text(30, 9, "f₀ = 1 kHz, Q = 1:\nganancia 1 lejos de f₀")
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "pico")


# ---------------------------------------------------------------- sensibilidad
@grafica
def sensibilidad():
    f0 = np.logspace(1, math.log10(23000), 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    th = 2 * np.pi * f0 / FS
    a.loglog(f0, 1 / (2 * np.sin(th)), "k", label="1/(2r sen θ) con r ≈ 1")
    b, aa = C.pico(100, -12, 2.0)
    p = np.roots(aa)[0]
    k = 1 / (2 * abs(p) * abs(math.sin(np.angle(p))))
    a.plot([100], [k], "ko", ms=3)
    a.text(120, k * 1.1, f"pico de 100 Hz: ×{k:.0f}")
    a.set_xlabel("f del polo (Hz), fs = 48 kHz")
    a.set_ylabel("|δp| / |δa₂|")
    a.legend(loc="upper right")
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "sensibilidad")


# ---------------------------------------------------------------- forma acoplada
@grafica
def acoplada():
    bits = 6
    s = 2 ** (bits - 2)
    fig, (p, q) = panel(2)
    pd, pc = [], []
    for i1 in range(-2 * s, 2 * s):
        for i2 in range(0, s):
            a1, a2 = i1 / s, i2 / s
            if a1 * a1 < 4 * a2:
                rr = math.sqrt(a2)
                c = -a1 / (2 * rr) if rr else 0
                if -1 <= c <= 1:
                    th = math.acos(c)
                    pd.append((rr * math.cos(th), rr * math.sin(th)))
    for i in range(0, s + 1):
        for j in range(1, s + 1):
            x, y = i / s, j / s
            if x * x + y * y < 1:
                pc.append((x, y))
    for a, pts, t in ((p, pd, "forma directa: a₁, a₂"), (q, pc, "forma acoplada: r cos θ, r sen θ")):
        t_ = np.linspace(0, np.pi / 2, 100)
        a.plot(np.cos(t_), np.sin(t_), color=G2, lw=0.6)
        a.plot([u for u, _ in pts], [v for _, v in pts], "k.", ms=1.6)
        a.set_xlim(0, 1.02)
        a.set_ylim(0, 1.02)
        a.set_aspect("equal")
        a.set_title(t, fontsize=7)
    guardar(fig, "acoplada")


# ---------------------------------------------------------------- ruido de redondeo
@grafica
def ruido():
    unos = np.logspace(-3.3, -0.3, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for th, est, et in ((np.pi / 4, "-", "θ = π/4"), (np.pi / 16, "--", "θ = π/16"), (np.pi / 64, ":", "θ = π/64")):
        rr = 1 - unos
        g = C.ganancia_ruido(-2 * rr * np.cos(th), rr * rr)
        a.loglog(unos, g, est, color="k", label=et)
    for rr in (0.9, 0.99, 0.999):
        coef = C.resonador(rr, math.pi / 4)
        a.loglog([1 - rr], [12 * C.ruido_medido(coef, n=200000)], "o", mfc="white", mec="k", ms=4)
    a.text(1.3e-3, 3, "círculos: medido en el modelo de 27a")
    a.set_xlabel("1 − r")
    a.set_ylabel("ganancia de ruido Σh²")
    a.legend(loc="upper right")
    guardar(fig, "ruido")


# ---------------------------------------------------------------- realimentación del error
@grafica
def re():
    b, aa = C.pico(100, -12, 2.0)
    f = np.logspace(0.5, math.log10(23900), 800)
    _, H1 = signal.freqz([1.0], aa, worN=f, fs=FS)
    _, H2 = signal.freqz([1.0, -2, 1], aa, worN=f, fs=FS)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogx(f, 20 * np.log10(np.abs(H1)), "k", label="1/A(z): sin realimentar")
    a.semilogx(f, 20 * np.log10(np.abs(H2)), "--", color="k", label="(1 − z⁻¹)²/A(z)")
    a.axhline(0, color=G2, lw=0.5)
    a.set_ylim(-60, 110)
    a.set_xlabel("f (Hz)")
    a.set_ylabel("ruido de salida (dB)")
    a.legend(loc="upper right")
    a.text(4, 85, "pico de 100 Hz, −12 dB")
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "re")


# ---------------------------------------------------------------- escalado
@grafica
def escalado():
    rs = 1 - np.logspace(-2.5, -0.3, 25)
    l1, li, l2 = [], [], []
    for rr in rs:
        n1, ni, n2 = C.normas([1.0], [1, -2 * rr * math.cos(math.pi / 4), rr * rr], n=40000)
        l1.append(n1)
        li.append(ni)
        l2.append(n2)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(1 - rs, l1, "k-", label="‖h‖₁: nunca desborda")
    a.loglog(1 - rs, li, "k--", label="máx |H|: senos")
    a.loglog(1 - rs, l2, ":", color=G1, label="‖h‖₂: ruido blanco")
    a.set_xlabel("1 − r  (θ = π/4)")
    a.set_ylabel("norma")
    a.legend(loc="upper right")
    guardar(fig, "escalado")


# ---------------------------------------------------------------- banda muerta
@grafica
def banda_muerta():
    coef = C.resonador(0.995, 0.3)
    y0 = [v for v, _ in C.BQ.biquad([20000] + [0] * 1600, coef, 0, 1)]
    y1 = [v for v, _ in C.BQ.biquad([20000] + [0] * 1600, coef, 1, 1)]
    fig, (p, q) = panel(2)
    n = np.arange(1400, 1600)
    p.plot(n, y0[1400:1600], "k", lw=0.7, label="redondeo")
    p.plot(n, y1[1400:1600], color=G1, lw=0.9, label="truncar hacia 0")
    p.set_xlabel("n")
    p.set_ylabel("y (LSB)")
    p.legend(loc="upper right", fontsize=7)
    p.set_ylim(-60, 75)
    mapa = C.mapa_ciclos()
    cot = np.array([C.cota_jackson(m[0], m[1]) for m in mapa])
    amp = np.array([m[2] for m in mapa])
    sel = amp > 0
    q.loglog(cot[sel], amp[sel], "k.", ms=1.5)
    x = np.array([0.5, 200])
    q.loglog(x, x, color=G1, label="medido = estimación")
    q.set_xlabel("estimación de Jackson (LSB)")
    q.set_ylabel("ciclo medido (LSB)")
    q.legend(loc="upper left")
    guardar(fig, "banda-muerta")


# ---------------------------------------------------------------- desbordamiento
@grafica
def desborde():
    v = np.linspace(-3, 3, 600)
    vuelta = ((v + 1) % 2) - 1
    fig, (p, q) = panel(2)
    p.plot(v, vuelta, "k", lw=0.8, label="vuelta")
    p.plot(v, np.clip(v, -1, 1), "--", color=G1, label="saturación")
    p.set_xlabel("suma (escala completa = 1)")
    p.set_ylabel("lo que se guarda")
    p.legend(loc="lower right", fontsize=7)
    o0, o1 = C.oscilacion(0, n=40), C.oscilacion(1, n=40)
    n = np.arange(1, 41)
    q.plot(n, np.array(o0) / 1000, "k.-", ms=2.5, lw=0.6, label="vuelta: no se apaga")
    q.plot(n, np.array(o1) / 1000, "o-", color=G1, mfc="white", ms=2.5, lw=0.6, label="saturación")
    q.set_xlabel("n (entrada nula)")
    q.set_ylabel("y (miles de LSB)")
    q.set_ylim(-40, 62)
    q.legend(loc="upper center", bbox_to_anchor=(0.56, 1.0), fontsize=7, ncol=2, handlelength=1.2,
             columnspacing=0.6)
    guardar(fig, "desborde")


# ---------------------------------------------------------------- look-ahead
@grafica
def lookahead():
    a_ = 0.8
    fig, (p, q) = panel(2, gridspec_kw={"width_ratios": [1, 1.7]})
    circulo(p)
    p.plot([a_], [0], "kx", ms=5)
    p.plot([-a_], [0], "x", color=G1, ms=5)
    p.plot([-a_], [0], "o", mfc="none", mec=G1, ms=6)
    p.text(a_, 0.2, "a", ha="center")
    p.text(-a_, 0.2, "−a", ha="center", color=G1)
    p.set_xlim(-1.3, 1.3)
    p.set_ylim(-1.3, 1.3)
    p.set_xticks([-1, 0, 1])
    p.set_yticks([-1, 0, 1])
    n = np.arange(20)
    imp = np.zeros(20)
    imp[0] = 1
    h1 = signal.lfilter([1], [1, -a_], imp)
    h2 = signal.lfilter([1, a_], [1, 0, -a_ * a_], imp)
    q.plot(n, h1, "k.", ms=5, label="y = a·y[n−1] + x")
    q.plot(n, h2, "o", mfc="none", mec=G1, ms=4, label="y = a²·y[n−2] + x + a·x[n−1]")
    q.set_xlabel("n")
    q.set_ylabel("h[n]")
    q.legend(loc="upper right", fontsize=7)
    guardar(fig, "lookahead")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
