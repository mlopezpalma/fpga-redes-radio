"""Gráficas pequeñas del capítulo 43: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos (calculos/cap43.py importa los de hdl/43a-nco, hdl/43b-cordic y hdl/43c-nco-dither).
Salida: png/43-g-<nombre>.png.   Uso: python figuras/43_graficas.py [nombre ...]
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

from calculos import cap43 as C  # noqa: E402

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
    fig.savefig(PNG / f"43-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- acumulador
@grafica
def acumulador():
    N, fcw = 4, 3
    n = np.arange(0, 17)
    fi = (n * fcw) % (1 << N)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.9, 1]})
    a.plot(n, n * fcw, ls=":", color=G1, label="φ sin desbordar")
    a.step(n, fi, where="post", color="k", label="φ[n] mod 2⁴")
    a.plot(n, fi, "o", ms=2.5, color="k")
    a.axhline(16, color=G2, lw=0.6)
    a.set_xlabel("n (ciclos)")
    a.set_ylabel("fase φ[n]")
    a.set_ylim(0, 30)
    a.legend(loc="upper left")
    t = np.linspace(0, 2 * np.pi, 200)
    b.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    for k in range(6):
        th = 2 * np.pi * fi[k] / 16
        b.plot(np.cos(th), np.sin(th), "o", ms=3, color="k")
        b.annotate(str(k), (np.cos(th), np.sin(th)), xytext=(1.25 * np.cos(th), 1.25 * np.sin(th)),
                   ha="center", va="center")
    b.set_aspect("equal")
    b.set_xlim(-1.5, 1.5)
    b.set_ylim(-1.5, 1.5)
    b.set_xticks([])
    b.set_yticks([])
    b.set_xlabel("θ = 2πφ/2⁴, n = 0 … 5")
    guardar(fig, "acumulador")


@grafica
def fout():
    N = 5
    fcw = np.arange(0, 1 << N)
    con_signo = np.where(fcw >= 1 << (N - 1), fcw - (1 << N), fcw)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(fcw, fcw / 2 ** N, "o", ms=2.5, mfc="white", color=G1, label="FCW sin signo")
    a.plot(fcw, con_signo / 2 ** N, "o", ms=2.5, color="k", label="FCW con signo (lo que se oye en IQ)")
    a.axhline(0.5, color=G1, ls="--", lw=0.6)
    a.axhline(-0.5, color=G1, ls="--", lw=0.6)
    a.axvline(16, color=G2, lw=0.6)
    a.text(16.6, -0.2, "FCW = 2ᴺ⁻¹\n(Nyquist)")
    a.set_xlabel("FCW (N = 5)")
    a.set_ylabel("f_out / f_clk")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "fout")


@grafica
def resolucion():
    N = np.arange(8, 41)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for f, est, et in ((100e6, "k-", "f_clk = 100 MHz"), (27e6, "--", "f_clk = 27 MHz (Tang Nano 20K)")):
        a.semilogy(N, f / 2.0 ** N, "-" if est == "k-" else "--", color="k" if est == "k-" else G1, label=et)
    a.plot([32], [100e6 / 2 ** 32], "o", ms=3, color="k")
    a.annotate("N = 32: 23,3 mHz", (32, 100e6 / 2 ** 32), xytext=(20, 1e-3), arrowprops={"arrowstyle": "-", "lw": 0.5})
    a.set_xlabel("bits del acumulador N")
    a.set_ylabel("Δf (Hz)")
    a.legend()
    guardar(fig, "resolucion")


@grafica
def nyquist():
    N = 8
    n = np.arange(0, 16)
    fig, (a, b) = panel()
    c = np.cos(2 * np.pi * (1 << (N - 1)) * n / 2 ** N)
    ml, _, _ = a.stem(n, c, linefmt="k-", markerfmt="ko", basefmt=" ")
    ml.set_markersize(2.5)
    a.set_title("FCW = 2ᴺ⁻¹: cos(πn) = (−1)ⁿ")
    a.set_xlabel("n")
    a.set_ylim(-1.3, 1.3)
    f1, f2 = 115, 256 - 115
    t = np.linspace(0, 15, 600)
    b.plot(t, np.sin(2 * np.pi * f1 * t / 256), color=G2, lw=0.6)
    b.plot(n, np.sin(2 * np.pi * f1 * n / 256), "o", ms=3, color="k", label="sen, FCW = 115")
    b.plot(n, np.sin(2 * np.pi * f2 * n / 256), "x", ms=3.5, color=G1, label="sen, FCW = 141")
    b.set_xlabel("n")
    b.set_title("FCW y 2ᴺ − FCW: seno opuesto")
    b.set_ylim(-1.4, 1.9)
    b.legend(loc="upper right", ncol=2, fontsize=7, handlelength=1, columnspacing=0.8)
    guardar(fig, "nyquist")


# ---------------------------------------------------------------- truncamiento
def error_norm(fcw, n, N=32, P=12):
    """e[n]/Δ = frac − ½, con frac la parte descartada de la fase (B = N − P bits)."""
    B = N - P
    fase = (np.arange(1, n + 1, dtype=np.int64) * fcw) % (1 << N)
    return (fase % (1 << B)) / (1 << B) - 0.5


@grafica
def error():
    f = C.fcw_con_L(12, 16)
    e = error_norm(f, 48)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ml, _, _ = a.stem(np.arange(1, 49), e, linefmt="k-", markerfmt="ko", basefmt=" ")
    ml.set_markersize(2.5)
    a.axhline(0.5, color=G1, ls="--", lw=0.6)
    a.axhline(-0.5, color=G1, ls="--", lw=0.6)
    a.set_xlabel("n")
    a.set_ylabel("e[n] / Δ")
    a.set_title(f"FCW = 0x{f:08X}: L = 16 valores en [−½, ½)")
    guardar(fig, "error")


@grafica
def periodo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for j, (L, gris) in enumerate(((2, "k"), (4, G1), (16, "k"))):
        e = error_norm(C.fcw_con_L(12, L), 32)
        off = 1.3 * (2 - j)
        a.plot(np.arange(1, 33), e + off, "o-", ms=2, lw=0.5, color=gris)
        a.text(33, off, f"L = {L}", va="center")
    a.set_yticks([])
    a.set_xlim(0, 37)
    a.set_xlabel("n")
    a.set_title("e[n]/Δ con mcd(FCW mod 2ᴮ, 2ᴮ) = 2ᴮ/L")
    guardar(fig, "periodo")


@grafica
def serie():
    L = 16
    k = np.arange(1, L // 2 + 1)
    ck = 1 / (2 * L * np.sin(np.pi * k / L))
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.bar(k, ck, width=0.5, color=G2, edgecolor="k", lw=0.5, label="|c_k|, sierra discreta de L = 16 valores")
    kk = np.linspace(0.8, L / 2, 200)
    a.plot(kk, 1 / (2 * np.pi * kk), color="k", label="1/(2πk), sierra continua")
    a.set_xlabel("armónico k")
    a.set_ylabel("|c_k|")
    a.legend()
    guardar(fig, "serie")


@grafica
def primer_orden():
    e = np.logspace(-4, -0.3, 60)
    th = np.linspace(0, 2 * np.pi, 721)
    res = [np.max(np.abs(np.sin(th - x) - (np.sin(th) - x * np.cos(th)))) for x in e]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(e, res, "k-", label="máx. |sen(θ−e) − (sen θ − e cos θ)|")
    a.loglog(e, e ** 2 / 2 + e ** 3 / 6, "--", color=G1, label="cota e²/2 + |e|³/6")
    x = 2 * np.pi / 2 ** 12 / 2
    a.axvline(x, color=G2, lw=0.6)
    a.text(x * 1.2, 1e-8, "Δ/2 con P = 12")
    a.set_xlabel("error de fase e (rad)")
    a.legend(loc="upper left")
    guardar(fig, "primer-orden")


@grafica
def espurio():
    L = 2 ** np.arange(1, 11)
    f = 20 * np.log10((np.pi / L) / np.sin(np.pi / L))
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogx(L, f, "ko-", ms=3, base=2)
    for x, y in zip(L[:3], f[:3]):
        a.annotate(coma(round(y, 2)) + " dB", (x, y), xytext=(6, 2), textcoords="offset points")
    a.set_xlabel("periodo del error L")
    a.set_ylabel("espurio + 6,02P (dB)")
    a.set_ylim(-0.3, 4.6)
    guardar(fig, "espurio")


def sfdr_p(L, Ps, A=24):
    out = []
    for P in Ps:
        f = C.fcw_con_L(P, L)
        s, c = C.nco_vec(f, 1 << 16, P=P, A=A)
        d, k0 = C.espectro(s, c, A)
        out.append(-C.peor_espurio(d, k0)[0])
    return np.array(out)


@grafica
def sfdr():
    Ps = np.arange(6, 15)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(Ps, 6.0206 * Ps, "-", color=G1, label="6,02·P")
    a.plot(Ps, sfdr_p(1 << 20, Ps), "ko", ms=3, label="medido en el modelo (L grande)")
    a.set_xlabel("bits de fase P")
    a.set_ylabel("SFDR (dB)")
    a.legend()
    guardar(fig, "sfdr")


# ---------------------------------------------------------------- amplitud
@grafica
def snr_amplitud():
    fig, (a, b) = panel()
    t = np.linspace(0, 1, 400)
    A = 4
    q = np.round(7 * np.sin(2 * np.pi * t))
    a.plot(t, 7 * np.sin(2 * np.pi * t), color=G1)
    a.step(t, q, where="mid", color="k")
    a.plot(t, (q - 7 * np.sin(2 * np.pi * t)) * 4 - 11, color="k", lw=0.6)
    a.text(1.02, -11, "error\n× 4", va="center", fontsize=7)
    a.set_title(f"A = {A}: niveles −7 … 7", fontsize=7)
    a.set_xlabel("t / periodo")
    s, _ = C.nco_vec(C.fcw_con_L(12, 16), 1 << 16, P=20, A=16) if False else (None, None)
    x = np.sin(2 * np.pi * np.arange(200000) * 0.0123456789) * 32767
    err = np.round(x) - x
    b.hist(err, bins=20, color=G2, edgecolor="k", lw=0.4, density=True)
    b.axhline(1, color="k", ls="--", lw=0.6)
    b.set_title("A = 16: error uniforme", fontsize=7)
    b.set_xlabel("error (LSB)")
    guardar(fig, "snr-amplitud")


def snr_vs(P=None, A=None, Ps=None, As=None):
    vals = []
    for p in (Ps if Ps is not None else [P] * len(As)):
        pass
    return vals


@grafica
def snr_fase():
    Ps = np.arange(6, 15)
    med = []
    for P in Ps:
        s, c = C.nco_vec(C.fcw_con_L(P, 1 << 20) | 1, 1 << 16, P=P, A=24)
        med.append(C.snr_medida(s, c, 24))
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(Ps, 6.0206 * Ps - 5.17, "-", color=G1, label="6,02·P − 5,17 dB")
    a.plot(Ps, med, "ko", ms=3, label="medido (A = 24, sin otro error)")
    a.set_xlabel("bits de fase P")
    a.set_ylabel("SNR (dB)")
    a.legend()
    guardar(fig, "snr-fase")


def snr_total_curvas(P=12, As=range(6, 21)):
    med = []
    for A in As:
        s, c = C.nco_vec(C.fcw_con_L(P, 1 << 20) | 1, 1 << 16, P=P, A=A)
        med.append(C.snr_medida(s, c, A))
    As = np.array(list(As))
    sa = 6.0206 * As + 1.7609
    sp = 6.0206 * P - 5.17
    tot = -10 * np.log10(10 ** (-sa / 10) + 10 ** (-sp / 10))
    return As, np.array(med), sa, sp, tot


@grafica
def snr_total():
    As, med, sa, sp, tot = snr_total_curvas()
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(As, sa, ":", color=G1, label="6,02·A + 1,76")
    a.axhline(sp, color=G1, ls="--", lw=0.7, label="6,02·P − 5,17 (P = 12)")
    a.plot(As, tot, "k-", label="suma de potencias de ruido")
    a.plot(As, med, "ko", ms=3, mfc="white", label="medido en el modelo")
    a.set_xlabel("bits de amplitud A")
    a.set_ylabel("SNR (dB)")
    a.set_ylim(30, 105)
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "snr-total")


# ---------------------------------------------------------------- simetría y memoria
@grafica
def simetria():
    P = 5
    m = 1 << (P - 2)
    k = np.arange(1 << P)
    tabla = np.sin(np.pi / 2 * (np.arange(m) + 0.5) / m)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    t = np.linspace(0, 1 << P, 400)
    a.plot(t, np.sin(2 * np.pi * t / (1 << P)), color=G2, lw=0.6)
    for kk in k:
        cuad, idx = kk >> (P - 2), kk & (m - 1)
        j = (m - 1 - idx) if cuad & 1 else idx
        v = -tabla[j] if cuad & 2 else tabla[j]
        a.plot(kk + 0.5, v, "o" if cuad == 0 else "s", ms=3, color="k", mfc="k" if cuad == 0 else "white")
    for q in range(1, 4):
        a.axvline(q * m, color=G1, ls=":", lw=0.6)
    a.axhline(0, color=G2, lw=0.4)
    a.text(0.3, -0.95, "tabla: 8 valores (●)")
    a.set_xlabel("k (P = 5: 32 fases por vuelta); la muestra va en k + ½")
    a.set_xlim(0, 32)
    guardar(fig, "simetria")


@grafica
def memoria():
    P = np.arange(8, 17)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(P, 2.0 ** P * 16 / 1024, "o-", ms=2.5, color=G1, label="tabla entera, A = 16")
    a.semilogy(P, 2.0 ** (P - 2) * 15 / 1024, "ko-", ms=2.5, label="cuarto de onda, A − 1 = 15 bits")
    a.set_xlabel("bits de fase P")
    a.set_ylabel("memoria (kbit)")
    a.legend()
    guardar(fig, "memoria")


@grafica
def dither():
    f = C.fcw_con_L(12, 16)
    n = 64
    e0 = error_norm(f, n)
    B = 20
    fase = (np.arange(1, n + 1, dtype=np.int64) * f) % (1 << 32)
    d = C.DITHER.lfsr(n) & ((1 << B) - 1)
    fd = (fase + d) % (1 << 32)
    e1 = (fase - ((fd >> B) << B)) / (1 << B) - 0.5
    fig, (a, b) = panel()
    a.plot(np.arange(1, n + 1), e0, "ko-", ms=1.8, lw=0.5)
    a.set_title("sin dither: periodo 16")
    a.set_xlabel("n")
    a.set_ylabel("e[n] / Δ")
    b.plot(np.arange(1, n + 1), e1, "o-", ms=1.8, lw=0.5, color="k")
    b.set_title("con dither de 20 bits (LFSR)")
    b.set_xlabel("n")
    for x in (a, b):
        x.set_ylim(-1.6, 0.7)
    guardar(fig, "dither")


# ---------------------------------------------------------------- CORDIC
@grafica
def rotacion():
    phi = math.atan(0.5)
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.5]})
    t = np.linspace(0, np.pi / 2, 100)
    a.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    a.annotate("", (1, 0), (0, 0), arrowprops={"arrowstyle": "->", "lw": 0.8})
    a.annotate("", (math.cos(phi), math.sin(phi)), (0, 0), arrowprops={"arrowstyle": "->", "lw": 0.8, "color": G1})
    a.annotate("", (1, 0.5), (0, 0), arrowprops={"arrowstyle": "->", "lw": 0.8})
    a.plot([1, 1], [0, 0.5], ":", color="k", lw=0.6)
    a.text(1.05, 0.62, "(1, ½)\n×√(1 + ¼)")
    a.text(0.25, 0.25, "φ = atan ½")
    a.set_aspect("equal")
    a.set_xlim(0, 1.6)
    a.set_ylim(0, 1.05)
    a.set_xticks([0, 1])
    a.set_yticks([0, 0.5, 1])
    n = np.arange(0, 13)
    b.plot(n, [1 / math.cos(math.atan(2.0 ** -i)) for i in n], "ko-", ms=2.5)
    b.set_xlabel("i")
    b.set_ylabel("1/cos φᵢ = √(1 + 2⁻²ⁱ)")
    b.xaxis.set_major_locator(plt.MaxNLocator(integer=True))
    guardar(fig, "rotacion")


def trayectoria(x, y, z, n, modo="rotacion"):
    xs, ys, zs = [x], [y], [z]
    for i in range(n):
        d = (1 if z >= 0 else -1) if modo == "rotacion" else (-1 if y >= 0 else 1)
        x, y, z = x - d * y * 2.0 ** -i, y + d * x * 2.0 ** -i, z - d * math.atan(2.0 ** -i)
        xs.append(x)
        ys.append(y)
        zs.append(z)
    return np.array(xs), np.array(ys), np.array(zs)


@grafica
def micro():
    K = 1 / C.CORDIC.ganancia(10)
    xs, ys, zs = trayectoria(K, 0, 1.0, 10)
    fig, (a, b) = panel()
    t = np.linspace(0, np.pi / 2, 100)
    a.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    for i in range(len(xs)):
        g = 1 / C.CORDIC.ganancia(i) * C.CORDIC.ganancia(10)
        a.plot([0, xs[i]], [0, ys[i]], color="k" if i in (0, 10) else G1, lw=0.6)
    a.plot(xs, ys, "ko", ms=2)
    a.plot(math.cos(1), math.sin(1), "x", color="k", ms=5)
    a.set_aspect("equal")
    a.set_title("(x_i, y_i), z₀ = 1 rad")
    b.plot(range(11), np.degrees(zs), "ko-", ms=2.5)
    b.axhline(0, color=G2, lw=0.5)
    b.set_xlabel("iteración i")
    b.set_ylabel("z_i (grados)")
    guardar(fig, "micro")


@grafica
def ganancia():
    n = np.arange(1, 17)
    k = [1 / C.CORDIC.ganancia(i) for i in n]
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(n, k, "ko-", ms=2.5, label="K_n = ∏ 1/√(1 + 2⁻²ⁱ)")
    a.axhline(1 / C.CORDIC.ganancia(64), color=G1, ls="--", lw=0.6, label="límite 0,607253")
    a.set_xlabel("iteraciones n")
    a.set_ylabel("K_n")
    a.legend()
    guardar(fig, "ganancia")


@grafica
def convergencia():
    n = np.arange(1, 21)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(n, [C.residuo_max(i) for i in n], "ko", ms=2.5, label="máx. |z_n| en 2001 ángulos")
    a.semilogy(n, np.arctan(2.0 ** -(n - 1)), "-", color=G1, label=r"cota atan $2^{-(n-1)}$")
    a.xaxis.set_major_locator(plt.MaxNLocator(integer=True))
    a.set_xlabel("iteraciones n")
    a.set_ylabel("ángulo residual (rad)")
    a.legend()
    guardar(fig, "convergencia")


@grafica
def rango():
    n = np.arange(1, 16)
    s = np.cumsum([math.degrees(math.atan(2.0 ** -i)) for i in range(15)])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(n, s, "ko-", ms=2.5, label="Σ atan 2⁻ⁱ, i < n")
    a.axhline(90, color=G1, ls="--", lw=0.6, label="90°")
    a.axhline(99.88, color="k", ls=":", lw=0.6, label="99,88°")
    a.set_xlabel("iteraciones n")
    a.set_ylabel("grados")
    a.set_ylim(40, 108)
    a.legend(loc="lower right")
    guardar(fig, "rango")


@grafica
def vectorizacion():
    xs, ys, zs = trayectoria(0.3, 0.8, 0.0, 10, "vectorizacion")
    fig, (a, b) = panel()
    for i in range(len(xs)):
        a.plot([0, xs[i]], [0, ys[i]], color="k" if i in (0, 10) else G1, lw=0.6)
    a.plot(xs, ys, "ko", ms=2)
    a.set_aspect("equal")
    a.set_xlabel("(0,3; 0,8) → eje x")
    b.plot(range(11), np.degrees(zs), "ko-", ms=2.5, label="z_i")
    b.axhline(math.degrees(math.atan2(0.8, 0.3)), color=G1, ls="--", lw=0.6, label="atan2(0,8; 0,3)")
    b.set_xlabel("iteración i")
    b.set_ylabel("grados")
    b.legend(loc="lower right")
    guardar(fig, "vectorizacion")


@grafica
def error_cordic():
    n = np.arange(4, 21, 2)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for w, est in ((12, "s"), (16, "o"), (20, "^")):
        e = [C.cordic_error(w, i, 4, paso=max(1, (1 << w) // 1024)) for i in n]
        a.semilogy(n, np.array(e) / 2 ** (w - 1), "k" + est + "-", ms=2.5, lw=0.6, mfc="white", label=f"W = {w}")
    a.semilogy(n, np.arctan(2.0 ** -(n - 1)), "--", color=G1, label=r"atan $2^{-(n-1)}$")
    a.set_xlabel("iteraciones n (G = 4)")
    a.set_ylabel("error / amplitud")
    a.legend(ncol=2, fontsize=7)
    guardar(fig, "error-cordic")


@grafica
def taylor():
    x = np.linspace(0.05, math.pi / 4, 400)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for g, est in ((5, "k-"), (7, "k--")):
        p = sum((-1) ** ((k - 1) // 2) * x ** k / math.factorial(k) for k in range(1, g + 1, 2))
        a.semilogy(x, np.abs(np.sin(x) - p), est, label=f"error, grado {g}")
        a.semilogy(x, x ** (g + 2) / math.factorial(g + 2), ":", color=G1)
    a.text(0.06, 3e-5, "gris: cotas |x|⁷/7! y |x|⁹/9!")
    a.set_ylim(1e-14, 1e-3)
    a.set_xlabel("x (rad)")
    a.legend(loc="lower right")
    guardar(fig, "taylor")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
