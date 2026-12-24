"""Gráficas pequeñas del capítulo 31: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
modelos bit a bit (calculos/cap31.py importa los de hdl/31a-eco, 31b-karplus, 31c-clasificador y la solución
31-e9-pasatodo). Salida: png/31-g-<nombre>.png.   Uso: python figuras/31_graficas.py [nombre ...]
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

from calculos import cap31 as C  # noqa: E402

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
    fig.savefig(PNG / f"31-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- eco
@grafica
def eco():
    h = C.respuesta_eco()
    fig, (a, b) = panel()
    n = np.flatnonzero(h)
    a.vlines(n, 0, h[n], color="k", lw=0.8)
    a.plot(n, h[n], "ko", ms=2.5)
    a.set_xlabel("n (muestras)")
    a.set_ylabel("y[n]")
    a.set_title("impulso en 31a: D = 100, g = 0,5", fontsize=7)
    k = np.arange(5)
    b.plot(k, 20 * np.log10(h[100 * k] / h[0]), "ko", ms=3, label="modelo bit a bit")
    kk = np.linspace(0, 4, 50)
    b.plot(kk, 20 * kk * math.log10(0.5), color=G1, lw=0.8, label="20·k·log₁₀ g")
    b.set_xlabel("eco k")
    b.set_ylabel("nivel (dB)")
    b.legend()
    guardar(fig, "eco")


@grafica
def peine():
    w = np.linspace(0, 2 * np.pi / 8 * 2.2, 2000)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for g, est in ((0.5, "-"), (0.9, "--")):
        a.plot(w / np.pi, 20 * np.log10(C.peine(w, 8, g)), "k", ls=est, label=f"g = {coma(g)}")
        a.axhline(20 * math.log10(1 / (1 - g)), color=G2, lw=0.5)
        a.axhline(20 * math.log10(1 / (1 + g)), color=G2, lw=0.5)
    for k in range(3):
        a.axvline(2 * k / 8, color=G1, lw=0.4, ls=":")
    a.text(0.03, 21, "1/(1 − g)", fontsize=7, color=G1)
    a.text(0.03, -9.3, "1/(1 + g)", fontsize=7, color=G1)
    a.set_xlabel("ω/π  (D = 8: picos en ω = 2πk/D)")
    a.set_ylabel("|H| (dB)")
    a.set_ylim(-10, 30)
    a.legend(loc="upper right", ncol=2)
    guardar(fig, "peine")


@grafica
def t60():
    g = np.linspace(0.05, 0.97, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for D, est in ((2400, ":"), (4800, "-"), (9600, "--")):
        a.plot(g, [C.t60(D, v) for v in g], "k", ls=est, label=f"D = {D} ({coma(D / FS * 1000)} ms)")
    a.plot([0.5], [C.t60(4800, 0.5)], "ko", ms=3.5)
    a.annotate("g = 0,5: 1 s", (0.5, C.t60(4800, 0.5)), (0.25, 4), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_yscale("log")
    a.set_xlabel("g")
    a.set_ylabel("T₆₀ (s)")
    a.legend()
    guardar(fig, "t60")


@grafica
def memoria():
    T = np.logspace(-2, 1, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(T, 16 * FS * T / 1024, "k", label="16 bits a 48 kHz")
    a.loglog(T, 24 * FS * T / 1024, "k--", label="24 bits a 48 kHz")
    for kb, txt in ((120, "iCE40 UP5K: BRAM"), (1016, "ECP5-25 y SPRAM de la UP5K (≈ 1 Mbit)"),
                    (144 * 36 + 64 * 288, "K26: BRAM y UltraRAM")):
        a.axhline(kb, color=G1, lw=0.5)
        a.text(0.0105, kb * 1.2, txt, fontsize=7, color=G1)
    a.set_ylim(5, 1e5)
    a.plot([4095 / FS], [64], "ko", ms=3)
    a.text(4095 / FS * 1.2, 40, "31a", fontsize=7)
    a.set_xlabel("tiempo de eco T (s)")
    a.set_ylabel("memoria (kbit)")
    a.legend(loc="lower right")
    guardar(fig, "memoria")


# ---------------------------------------------------------------- reverberación
@grafica
def sabine():
    al = np.linspace(0.03, 0.6, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for V, est in ((50, ":"), (210, "-"), (2000, "--")):
        S = 6 * V ** (2 / 3) if V != 210 else C.sala()[1]
        a.plot(al, C.sabine(V, S, al), "k", ls=est, label=f"V = {V} m³")
    V, S, T = C.sala()
    a.plot([C.SALA["alfa"]], [T], "ko", ms=3.5)
    a.annotate("aula del texto", (C.SALA["alfa"], T), (0.2, 3.5), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_yscale("log")
    a.set_xlabel("absorción media ᾱ")
    a.set_ylabel("T₆₀ (s)")
    a.legend()
    guardar(fig, "sabine")


@grafica
def pasatodo():
    w = np.linspace(0, np.pi / 2, 1000)
    D, g = 8, 0.7
    z = np.exp(1j * w)
    Hap = (-g + z ** -D) / (1 - g * z ** -D)
    fig, (a, b) = panel()
    a.plot(w / np.pi, 20 * np.log10(np.abs(Hap)), "k", label="pasa todo")
    a.plot(w / np.pi, 20 * np.log10(C.peine(w, D, g)), color=G1, ls="--", label="peine")
    a.set_xlabel("ω/π")
    a.set_ylabel("|H| (dB)")
    a.set_ylim(-6, 12)
    a.legend(loc="upper center", ncol=2)
    m = C.AP.Pasatodo(16, 12)
    h = [m.muestra(16384 if n == 0 else 0, D, C.ECO.q15(g)) for n in range(60)]
    n = np.arange(60)
    b.vlines(n, 0, h, color="k", lw=0.7)
    b.set_xlabel("n")
    b.set_ylabel("h[n] (26.9, bit a bit)")
    guardar(fig, "pasatodo")


@grafica
def edc():
    h = C.reverb()
    t = np.arange(len(h)) / FS
    e = C.edc_db(h)
    fig, (a, b) = panel()
    p = 10 * np.log10(h ** 2 / (h ** 2).max() + 1e-12)
    a.plot(t, p, color=G1, lw=0.3)
    t0 = 0.5
    m = t >= t0
    a.fill_between(t[m], -120, p[m], color="0.85")
    a.axvline(t0, color="k", lw=0.6)
    a.text(t0 + 0.05, -15, "∫ desde t", fontsize=7)
    a.set_ylim(-110, 3)
    a.set_xlabel("t (s)")
    a.set_ylabel("h² (dB)")
    b.plot(t, e, "k", label="EDC del modelo")
    T = C.t60_medido(h)
    m = (e <= -5) & (e >= -35)
    c = np.polyfit(t[m], e[m], 1)
    b.plot(t, np.polyval(c, t), color=G1, ls="--", label=f"recta de −5 a −35 dB: T₆₀ = {coma(round(T, 2))} s")
    b.set_ylim(-70, 2)
    b.set_xlim(0, 1.6)
    b.set_xlabel("t (s)")
    b.set_ylabel("EDC (dB)")
    b.legend(loc="lower left")
    guardar(fig, "edc")


# ---------------------------------------------------------------- compresor
@grafica
def compresor():
    L = np.linspace(-60, 0, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for R, est in ((1, ":"), (2, "--"), (4, "-"), (1e9, "-.")):
        a.plot(L, C.compresor(L, -20, R), "k", ls=est, lw=0.8, label="R = ∞" if R > 100 else f"R = {R}")
    a.plot([-8], [C.compresor(np.array(-8.0), -20, 4)], "ko", ms=3)
    a.axvline(-20, color=G2, lw=0.5)
    a.text(-19.5, -55, "umbral T", fontsize=7, color=G1)
    a.set_xlabel("nivel de entrada (dBFS)")
    a.set_ylabel("nivel de salida (dBFS)")
    a.legend(loc="upper left", ncol=2)
    guardar(fig, "compresor")


@grafica
def envolvente():
    n = np.arange(int(0.12 * FS))
    x = np.where((n > 0.01 * FS) & (n < 0.05 * FS), np.sin(2 * np.pi * 1000 * n / FS), 0.0)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(n / FS * 1000, np.abs(x), color=G2, lw=0.3, label="|x|")
    for k, est in ((6, "-"), (9, "--"), (12, ":")):
        a.plot(n / FS * 1000, C.envolvente(x, k), "k", ls=est, lw=0.8,
               label=f"α = 2⁻{''.join('⁰¹²³⁴⁵⁶⁷⁸⁹'[int(c)] for c in str(k))}: τ = {coma(round(2 ** k / FS * 1000, 1))} ms")
    a.set_xlabel("t (ms)")
    a.set_ylabel("envolvente")
    a.legend(loc="upper right", fontsize=7)
    guardar(fig, "envolvente")


# ---------------------------------------------------------------- Karplus-Strong
@grafica
def lazo():
    f = np.linspace(0, FS / 2, 500)
    g = C.G_KS / 65536
    fig, (a, b) = panel()
    a.plot(f / 1000, g * np.cos(np.pi * f / FS), "k")
    a.axhline(g, color=G2, lw=0.5)
    a.set_xlabel("f (kHz)")
    a.set_ylabel("|G(f)| = g·cos(πf/fs)")
    # retardo de fase del promedio: 1/2 muestra a toda frecuencia
    w = np.linspace(0.01, np.pi - 0.01, 300)
    H = (1 + np.exp(-1j * w)) / 2
    b.plot(w / np.pi, -np.angle(H) / w, "k")
    b.set_ylim(0, 1)
    b.set_xlabel("ω/π")
    b.set_ylabel("retardo (muestras)")
    guardar(fig, "lazo")


@grafica
def afinacion():
    D = np.arange(10, 400)
    f0 = C.f0_ks(D)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogx(f0, 1200 * np.log2((D + 0.5) / (D - 0.5)) / 2, "k", label="error máximo: medio paso de D")
    a.semilogx(f0, 866 / D, color=G1, ls="--", label="≈ 866/D cents")
    a.axhline(5, color=G2, lw=0.5)
    a.text(130, 6.5, "5 cents", fontsize=7, color=G1)
    a.set_ylim(0, 45)
    a.set_xlabel("f₀ (Hz), fs = 48 kHz")
    a.set_ylabel("cents")
    a.legend(loc="upper left")
    guardar(fig, "afinacion")


@grafica
def caida():
    k = np.arange(1, 21)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.semilogy(k, [6.908 * C.tau_armonico(v) for v in k], "k", label="teoría: g·cos(πkf₀/fs) por periodo")
    km = [1, 2, 3, 5, 8, 12, 16, 20]
    a.semilogy(km, [6.908 * C.decaimiento_medido(v)[0] for v in km], "ko", ms=3, mfc="white",
               label="medido en el modelo de 31b")
    a.set_xlabel("armónico k (f₀ = 482 Hz)")
    a.set_ylabel("T₆₀ del armónico (s)")
    a.legend()
    guardar(fig, "caida")


# ---------------------------------------------------------------- clasificador
@grafica
def mitchell():
    m = np.linspace(0, 1, 400)
    fig, (a, b) = panel()
    a.plot(m, np.log2(1 + m), "k", label="log₂(1 + m)")
    a.plot(m, m, color=G1, ls="--", label="m (Mitchell)")
    a.set_xlabel("mantisa m")
    a.legend()
    e = C.mitchell_error(m)
    b.plot(m, e, "k")
    i = int(np.argmax(e))
    b.plot([m[i]], [e[i]], "ko", ms=3)
    b.text(0.33, 0.01, f"máximo {coma(round(e[i], 4))}\nen m = 1/ln 2 − 1", fontsize=7)
    b.set_xlabel("mantisa m")
    b.set_ylabel("error (octavas)")
    guardar(fig, "mitchell")


@grafica
def rasgos():
    fig, (a, b) = panel()
    f = np.logspace(2, math.log10(8000), 200)
    a.semilogx(f, 2 * np.sin(np.pi * f / FS), "k", label="2·sin(πf/fs)")
    rng = np.random.default_rng(5)
    fs_, rs = [], []
    for fr in np.logspace(2, math.log10(8000), 14):
        x = np.round(10000 * np.sin(2 * np.pi * fr * np.arange(C.CLA.N) / FS + rng.uniform(0, 6)))
        xp = np.concatenate([[x[0]], x[:-1]])
        fs_.append(fr)
        rs.append(np.abs(x - xp).sum() / np.abs(x).sum())
    a.semilogx(fs_, rs, "ko", ms=3, mfc="white", label="tono de 512 muestras")
    a.set_xlabel("f (Hz)")
    a.set_ylabel("D/A")
    a.legend(loc="upper left")
    N = np.array([16, 32, 64, 128, 256, 512, 1024, 2048])
    b.semilogx(N, np.sqrt(np.pi * np.log(N)), "k", label="ruido: √(π ln N), asintótica")
    med = [np.median([np.abs(v := rng.normal(0, 1, n)).max() / np.abs(v).mean() for _ in range(200)]) for n in N]
    b.semilogx(N, med, "ko", ms=3, mfc="white", label="ruido simulado")
    b.axhline(math.pi / 2, color=G1, ls="--", lw=0.7)
    b.text(300, 1.7, "tono: π/2", fontsize=7, color=G1)
    b.set_xlabel("N (muestras)")
    b.set_ylabel("M/(A/N)")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "rasgos")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
        print("ok", nombre)
