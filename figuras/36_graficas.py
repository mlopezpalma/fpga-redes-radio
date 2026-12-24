"""Gráficas pequeñas del capítulo 36: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap36.py, que importa los modelos de hdl/36a-8b10b, hdl/36b-alineador y hdl/36c-prbs.
Salida: png/36-g-<nombre>.png.   Uso: python figuras/36_graficas.py [nombre ...]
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

from calculos import cap36 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2, G3 = "0.45", "0.7", "0.85"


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
        if a.get_xscale() == "linear" and not getattr(a, "categorico", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"36-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def eficiencia():
    fig, (a, b) = panel(2)
    cods = [("8b/10b", 8, 10), ("64b/66b", 64, 66), ("128b/130b", 128, 130)]
    x = np.arange(3)
    a.bar(x, [100 * m / n for _, m, n in cods], color=[G2, G1, "k"], width=0.6)
    for i, (_, m, n) in enumerate(cods):
        a.text(i, 100 * m / n + 1.5, coma(round(100 * m / n, 1)) + " %", ha="center")
    a.set_xticks(x, [c for c, _, _ in cods])
    a.categorico = True
    a.set_ylim(0, 112)
    a.set_ylabel("eficiencia m/n (%)")
    gen = [("PCIe 1", 2.5, 0.8), ("PCIe 2", 5, 0.8), ("PCIe 3", 8, 128 / 130)]
    xx = np.arange(3)
    b.bar(xx - 0.18, [g for _, g, _ in gen], width=0.34, color=G2, label="de línea (GT/s)")
    b.bar(xx + 0.18, [g * e for _, g, e in gen], width=0.34, color="k", label="útil (Gb/s)")
    b.set_xticks(xx, [g for g, _, _ in gen])
    b.categorico = True
    b.set_ylabel("velocidad por carril")
    b.legend(loc="upper left")
    guardar(fig, "eficiencia")


@grafica
def rds():
    b = C.bits_8b10b(60)
    ba = C.bits_azar(600, semilla=7)
    fig, (a, c) = panel(2, gridspec_kw={"width_ratios": [1.3, 1]})
    n = np.arange(1, 601)
    a.plot(n, C.rds(ba, 0), color=G1, lw=0.7, label="bits al azar")
    a.plot(n, C.rds(b), color="k", lw=0.8, label="8b/10b")
    a.plot(n, np.sqrt(n), ":", color=G1)
    a.plot(n, -np.sqrt(n), ":", color=G1)
    a.set_xlabel("bit n")
    a.set_ylabel("RDS[n]")
    a.legend(loc="lower left")
    s = C.rds(b)[:80]
    c.step(np.arange(1, 81), s, where="mid", color="k")
    for k in range(0, 81, 10):
        c.axvline(k + 0.5, color=G3, lw=0.5)
    c.axhline(3, color=G1, ls="--", lw=0.5)
    c.axhline(-3, color=G1, ls="--", lw=0.5)
    c.set_ylim(-3.8, 3.8)
    c.set_xlabel("bit n (8 símbolos)")
    guardar(fig, "rds")


@grafica
def deriva():
    tau = 20.0
    t = np.linspace(0, 60, 1200)
    x = np.where((t > 5) & (t < 35), 1.0, -1.0)
    from scipy.signal import lfilter
    dt = t[1] - t[0]
    a_ = math.exp(-dt / tau)
    from scipy.signal import lfilter_zi
    v = lfilter([1 - a_], [1, -a_], x, zi=-lfilter_zi([1 - a_], [1, -a_]))[0]
    fig, (a, b) = panel(2)
    a.plot(t, x, color=G1, lw=0.7, label="x(t)")
    a.plot(t, v, "k", label="v(t), línea base")
    sel = t <= 30
    a.fill_between(t[sel], 0, x[sel] * np.exp(-(30 - t[sel]) / tau), color=G3, label="núcleo · x")
    a.axvline(30, color=G1, ls=":", lw=0.6)
    a.set_xlabel(r"$t\,/\,T_b$ (τ = 20 bits)")
    a.legend(loc="upper right", fontsize=7)
    bb = C.bits_8b10b(2000)
    ba = C.bits_azar(len(bb), semilla=3)
    n = np.arange(len(bb))
    b.plot(n, C.deriva(ba, 100), color=G1, lw=0.6, label="al azar")
    b.plot(n, C.deriva(bb, 100), "k", lw=0.7, label="8b/10b")
    b.set_xlim(0, 4000)
    b.set_xlabel("bit n (τ = 100 bits)")
    b.set_ylabel("v / A")
    b.legend(loc="lower right")
    guardar(fig, "deriva")


@grafica
def espectro_nrz():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    f, p = C.psd(C.bits_azar(400_000), 512)
    a.plot(f, 10 * np.log10(p + 1e-12), color=G1, lw=0.6, label="medida, al azar")
    ff = np.linspace(1e-3, 0.5, 400)
    a.plot(ff, 10 * np.log10(np.sinc(ff) ** 2), "k--", lw=0.7, label=r"sinc²$(fT_b)$")
    f2, p2 = C.psd(C.bits_8b10b(40_000), 512)
    a.plot(f2, 10 * np.log10(p2 + 1e-12), "k", lw=0.8, label="medida, 8b/10b")
    a.set_ylim(-30, 3)
    a.set_xlim(0, 0.5)
    a.set_xlabel(r"$f\,/\,f_b$")
    a.set_ylabel(r"$S(f)\,/\,T_b$ (dB)")
    a.legend(loc="lower left")
    guardar(fig, "espectro-nrz")


@grafica
def ojo():
    fig, (a, b) = panel(2)
    tt = np.linspace(0.3, 4, 300)
    a.plot(tt, C.ojo_teorico(tt), "k")
    a.axhline(0, color=G2, lw=0.5)
    a.axvline(math.log(2), color=G1, ls=":", lw=0.6)
    a.text(math.log(2) + 0.05, -0.6, "ln 2")
    for x in (1, 2, 3):
        a.plot(x, C.ojo_medido(C.bits_azar(50_000), x), "o", ms=3, mfc="white", color="k")
    a.set_xlabel(r"$T_b\,/\,\tau$")
    a.set_ylabel("apertura h / A")
    a.set_ylim(-1, 1)
    # respuesta a un pulso: cursor principal y residuos
    ta = 1.0
    k = np.arange(0, 6)
    pk = (1 - math.exp(-ta)) * np.exp(-ta * k)
    b.bar(k, pk, color=["k"] + [G1] * 5, width=0.5)
    b.set_xlabel(r"muestra tras el bit ($T_b/\tau$ = 1)")
    b.set_ylabel("respuesta a un bit")
    b.text(1.2, pk[0] * 0.85, "cursor principal")
    b.text(2.2, pk[1] * 0.75, "interferencia (ISI)", color=G1)
    guardar(fig, "ojo")


@grafica
def ber():
    q = 3.0
    y = np.linspace(-2.2, 2.2, 600)
    s = 1 / q
    g = lambda m: np.exp(-0.5 * ((y - m) / s) ** 2) / (s * math.sqrt(2 * math.pi))
    fig, (a, b) = panel(2)
    a.plot(y, g(-1), color=G1)
    a.plot(y, g(1), "k")
    a.fill_between(y[y < 0], 0, g(1)[y < 0], color=G2)
    a.fill_between(y[y > 0], 0, g(-1)[y > 0], color=G3)
    a.axvline(0, color="k", ls=":", lw=0.6)
    a.text(-1.9, 1.0, "«0»")
    a.text(1.55, 1.0, "«1»")
    a.set_xlabel("y en el instante de muestreo (Q = 3)")
    a.set_ylabel("densidad")
    qq = np.linspace(0, 8, 200)
    b.semilogy(qq, C.Q(qq), "k")
    for p in (1e-9, 1e-12):
        x = C.Qinv(p)
        b.plot([x, x], [1e-16, p], ":", color=G1)
        b.plot(x, p, "o", ms=3, color="k")
        b.text(x - 0.15, p * 30, coma(round(x, 2)), ha="right")
    b.set_ylim(1e-15, 1)
    b.set_xlabel("Q")
    b.set_ylabel("BER = Q(Q)")
    guardar(fig, "ber")


@grafica
def q_aprox():
    x = np.linspace(1, 8, 200)
    fig, (a, b) = panel(2)
    a.semilogy(x, C.Q(x), "k", label="Q(x)")
    a.semilogy(x, C.Q_aprox(x), "--", color=G1, label="aproximación")
    a.semilogy(x, 0.5 * np.exp(-x * x / 2), ":", color=G1, label="½·exp(−x²/2)")
    a.set_xlabel("x")
    a.legend(loc="lower left", fontsize=7)
    b.plot(x, 100 * (C.Q_aprox(x) / C.Q(x) - 1), "k")
    b.set_xlabel("x")
    b.set_ylabel("error relativo (%)")
    b.set_ylim(0, 60)
    guardar(fig, "q-aprox")


@grafica
def banera():
    ui, dj, sg = 100.0, 20.0, 2.0
    x = np.linspace(0, ui, 600)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.4, 1]})
    a.semilogy(x, np.clip(C.banera(x, ui, dj, sg), 1e-18, 1), "k")
    a.semilogy(x, np.clip(C.banera(x, ui, 0, sg), 1e-18, 1), "--", color=G1, label="DJ = 0")
    a.axhline(1e-12, color=G2, lw=0.5)
    a.set_ylim(1e-16, 1)
    a.set_xlabel("instante de muestreo x (ps), UI = 100 ps")
    a.set_ylabel("BER(x)")
    a.legend(loc="lower center")
    t = np.linspace(-20, 20, 400)
    gauss = lambda m: np.exp(-0.5 * ((t - m) / sg) ** 2) / (sg * math.sqrt(2 * math.pi))
    b.plot(t, 0.5 * gauss(-dj / 2) + 0.5 * gauss(dj / 2), "k")
    b.annotate("", (-dj / 2, 0.12), (dj / 2, 0.12), arrowprops=dict(arrowstyle="<->", lw=0.6))
    b.text(0, 0.125, "DJ(δδ)", ha="center")
    b.set_xlabel("posición del flanco (ps)")
    b.set_ylim(0, 0.14)
    guardar(fig, "banera")


@grafica
def tj():
    ber = np.logspace(-16, -3, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for sg, est in ((1, ":"), (2, "-"), (4, "--")):
        a.semilogx(ber, [C.tj(p, 20, sg) for p in ber], "k" + est, label=f"σ = {sg} ps")
    a.axvline(1e-12, color=G2, lw=0.5)
    a.axhline(100, color=G1, lw=0.5)
    a.text(3e-14, 103, "1 UI a 10 Gb/s")
    a.set_ylim(20, 112)
    a.invert_xaxis()
    a.set_xlabel("BER")
    a.set_ylabel("TJ (ps), DJ = 20 ps")
    a.legend(loc="upper left")
    guardar(fig, "tj")


@grafica
def convolucion():
    t, pdf, cola = C.cola_convolucion(20.0, 2.0)
    fig, (a, b) = panel(2)
    tt = np.linspace(-9.99, 9.99, 400)
    a.plot(tt, C.pdf_sinusoidal(tt, 10), color=G1, label="DJ sinusoidal")
    a.plot(t, pdf, "k", label="DJ * RJ")
    a.fill_between(t, 0, pdf, color=G3)
    a.set_xlim(-20, 20)
    a.set_ylim(0, 0.25)
    a.set_xlabel("t (ps)")
    a.legend(loc="upper center", fontsize=7)
    sel = t > 0
    b.semilogy(t[sel], np.clip(cola[sel], 1e-18, 1), "k", label="exacta")
    dd = 0.5 * C.Q((t[sel] - 10) / 2.0) + 0.5 * C.Q((t[sel] + 10) / 2.0)
    b.semilogy(t[sel], dd, "--", color=G1, label="dual-Dirac")
    b.axhline(1e-12, color=G2, lw=0.5)
    b.set_ylim(1e-16, 1)
    b.set_xlabel("t (ps)")
    b.set_ylabel("cola P(flanco > t)")
    b.legend(loc="lower left", fontsize=7)
    guardar(fig, "convolucion")


@grafica
def prbs():
    pb = C.prbs_bits()
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.6, 1]})
    n = np.arange(60)
    a.step(n, pb[:60], where="post", color="k")
    a.set_ylim(-0.3, 1.5)
    a.set_yticks([0, 1])
    a.set_xlabel("bit n (PRBS7)")
    i0 = int(np.flatnonzero(pb != np.roll(pb, 1))[0])   # empieza en una frontera de racha
    hist = np.bincount(C.rachas(np.roll(pb, -i0)))[1:]
    b.bar(np.arange(1, len(hist) + 1), hist, color="k", width=0.6)
    b.set_xlabel("longitud de racha")
    b.set_ylabel("rachas por periodo")
    guardar(fig, "prbs")


@grafica
def autocorrelacion():
    pb = C.prbs_bits()
    ac = C.autocorrelacion(pb)
    k = np.arange(-40, 260)
    fig, (a, b) = panel(2)
    a.plot(k, ac[k % 127], "k", lw=0.7)
    a.set_xlabel("desplazamiento k (bits)")
    a.set_ylabel("R(k)")
    b.plot(np.arange(1, 127), ac[1:], "ko", ms=1.5)
    b.axhline(-1 / 127, color=G1, ls="--", lw=0.6)
    b.set_ylim(-0.02, 0.005)
    b.set_xlabel("k (1 a 126)")
    b.text(10, -0.015, "−1/127")
    guardar(fig, "autocorrelacion")


@grafica
def espectro_prbs():
    L = 127
    k = np.arange(0, 3 * L)
    p = np.where(k == 0, 1 / L ** 2, (L + 1) / L ** 2 * np.sinc(k / L) ** 2)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.vlines(k[1:] / L, 1e-7, p[1:], color="k", lw=0.4)
    a.plot(0, p[0], "ko", ms=2.5)
    ff = np.linspace(0.001, 3, 600)
    a.semilogy(ff, (L + 1) / L ** 2 * np.sinc(ff) ** 2, "--", color=G1, lw=0.6)
    a.set_yscale("log")
    a.set_ylim(1e-6, 1e-1)
    a.set_xlabel(r"$f\,/\,f_b$ (rayas cada $f_b$/127)")
    a.set_ylabel("potencia de la raya")
    guardar(fig, "espectro-prbs")


@grafica
def multiplicacion():
    gen = C.MP.genera(6, inyecta=(2,))
    e = [x for x, _ in C.MP.comprueba(gen)]
    bits = np.array([(w >> (9 - i)) & 1 for w in e for i in range(10)])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.vlines(np.flatnonzero(bits), 0, 1, color="k", lw=1.2)
    a.axvspan(0, 10, color=G3)
    a.text(1, 1.05, "llenado")
    for d, t_, h in ((0, "error", 1.05), (6, "+6", 1.05), (7, "+7", 1.18)):
        a.text(20 + d, h, t_, ha="center", fontsize=7)
    a.set_ylim(0, 1.35)
    a.set_xlim(0, 60)
    a.set_yticks([])
    a.set_xlabel("bit del comprobador (un bit invertido en el 20)")
    guardar(fig, "multiplicacion")


@grafica
def confianza():
    cl = np.linspace(0.5, 0.999, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for e, est in ((0, "-"), (1, "--"), (3, ":")):
        a.plot(100 * cl, [C.bits_confianza(1e-12, c, e) / 1e12 for c in cl], "k" + est,
               label=f"{e} " + ("error" if e == 1 else "errores"))
    a.axvline(95, color=G2, lw=0.5)
    a.set_xlabel("confianza CL (%)")
    a.set_ylabel("bits / 10¹² (BER < 10⁻¹²)")
    a.legend(loc="upper left")
    guardar(fig, "confianza")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
