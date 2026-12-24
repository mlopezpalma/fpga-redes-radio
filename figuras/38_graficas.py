"""Gráficas pequeñas del capítulo 38: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap38.py, que importa los modelos de hdl/38a-cuadratura, hdl/38b-pid (y su planta) y hdl/38c-pwm.
Salida: png/38-g-<nombre>.png.   Uso: python figuras/38_graficas.py [nombre ...]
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

from calculos import cap38 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"


def grafica(f):
    GRAFICAS[f.__name__.replace("_", "-")] = f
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
    fig.savefig(PNG / f"38-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- PWM
@grafica
def pwm_espectro():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.4]})
    t = np.linspace(-1, 1, 801)
    D = 0.25
    x = (np.abs(((t + 0.5) % 1) - 0.5) < D / 2).astype(float)
    a.plot(t, x, "k")
    a.axhline(D, color=G1, ls=":", label="media D")
    a.set_xlabel("t / Tₚ")
    a.set_ylabel("salida (V)")
    a.legend(loc="upper right")
    a.set_ylim(-0.1, 1.35)
    k = np.arange(0, 13)
    for D, m, c in ((0.25, "o", "k"), (0.5, "s", G1)):
        b.plot(k, np.abs(C.ck_pwm(k, D)), m, ms=2.8, color=c, label=f"D = {coma(D)}")
        b.vlines(k, 0, np.abs(C.ck_pwm(k, D)), color=c, lw=0.6)
    b.set_xlabel("armónico k")
    b.set_ylabel("|cₖ| / V")
    b.legend()
    guardar(fig, "pwm-espectro")


@grafica
def rizado():
    fig, (a, b) = panel(2)
    f, D = 20e3, 0.5
    tau = C.M["L"] / C.M["R"]
    Tp = 1 / f
    imin = C.VBUS / C.M["R"] * (1 - math.exp(-D * Tp / tau)) * math.exp(-(1 - D) * Tp / tau) / (1 - math.exp(-Tp / tau))
    imax = imin + float(C.rizado(D, f))
    t1 = np.linspace(0, D * Tp, 60)
    t2 = np.linspace(0, (1 - D) * Tp, 60)
    ii = np.r_[C.VBUS / C.M["R"] + (imin - C.VBUS / C.M["R"]) * np.exp(-t1 / tau), imax * np.exp(-t2 / tau)]
    tt = np.r_[t1, D * Tp + t2] * 1e6
    for k in range(3):
        a.plot(tt + k * Tp * 1e6, ii, "k")
    a.set_xlabel("t (µs)")
    a.set_ylabel("i (A)")
    a.set_title("20 kHz, D = 0,5, motor parado", fontsize=7)
    Ds = np.linspace(0, 1, 101)
    for f, c in ((20e3, "k"), (100e3, G1)):
        b.plot(Ds, C.rizado(Ds, f), color=c, label=f"{coma(f / 1e3)} kHz")
        b.plot(Ds, C.rizado_lineal(Ds, f), ":", color=c)
    b.set_xlabel("ciclo de trabajo D")
    b.set_ylabel("Δi pico a pico (A)")
    b.legend()
    guardar(fig, "rizado")


# ---------------------------------------------------------------- encoder
@grafica
def encoder():
    N = 4
    th = np.linspace(0, 2 * math.pi / N * 2.5, 600)
    ab = np.array([C.ENC.encoder(x, N) for x in th])
    m = C.ENC.Cuadratura()
    pos = []
    for k, (x, y) in enumerate(ab):
        pos.append(m.paso(x, y, 0, int(k < 2))["pos"])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    g = th / (2 * math.pi) * 360
    a.plot(g, ab[:, 0] * 0.8 + 3.2, "k")
    a.plot(g, ab[:, 1] * 0.8 + 2.0, "k")
    a.text(-6, 3.5, "A", ha="right", va="center")
    a.text(-6, 2.3, "B", ha="right", va="center")
    a.step(g, np.array(pos) / max(pos) * 1.6, "k", where="post", lw=0.8)
    a.text(-6, 0.8, "pos", ha="right", va="center")
    a.set_yticks([])
    a.set_xlabel("ángulo del eje (°), encoder de N = 4 líneas: 4N = 16 flancos por vuelta")
    a.spines["left"].set_visible(False)
    guardar(fig, "encoder")


@grafica
def metodo_m():
    fig, (a, b) = panel(2)
    T, n = 1.0, 6
    t = np.linspace(0, 3.3, 2000)
    r = 6.4
    fl = np.floor(t * r)
    a.step(t, fl, "k", where="post")
    for k in range(4):
        a.axvline(k * T, color=G2, lw=0.6)
    a.set_xlabel("t / T")
    a.set_ylabel("flancos contados")
    a.set_title("6,4 flancos por T: se cuentan 6 o 7", fontsize=7)
    rpm = np.logspace(1, 4, 100)
    b.loglog(rpm, C.err_m(rpm) * 100, "k")
    b.set_xlabel("velocidad (min⁻¹)")
    b.set_ylabel("error relativo máximo (%)")
    b.set_title("N = 1024, T = 1 ms", fontsize=7)
    guardar(fig, "metodo-m")


@grafica
def metodo_t():
    fig, (a, b) = panel(2)
    t = np.linspace(0, 1, 1000)
    a.plot(t, (np.sin(2 * math.pi * 2.2 * t) > 0) * 0.8 + 1.2, "k")
    rel = (np.arange(len(t)) % 40 < 20) * 0.6
    a.plot(t, rel, color=G1, lw=0.5)
    a.set_yticks([])
    a.set_xlabel("t: m ciclos de reloj fc entre dos subidas de A")
    rpm = np.logspace(1, 4, 100)
    b.loglog(rpm, C.err_t(rpm) * 100, "k")
    b.set_xlabel("velocidad (min⁻¹)")
    b.set_ylabel("error relativo máximo (%)")
    b.set_title("N = 1024, fc = 27 MHz", fontsize=7)
    guardar(fig, "metodo-t")


@grafica
def cruce():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    rpm = np.logspace(1, 4.2, 200)
    a.loglog(rpm, C.err_m(rpm) * 100, "k", label="por cuenta (T = 1 ms)")
    a.loglog(rpm, C.err_t(rpm) * 100, color=G1, label="por periodo (fc = 27 MHz)")
    a.loglog(rpm, np.minimum(C.err_m(rpm), C.err_t(rpm)) * 100, ":", color="k", lw=1.6, label="el mejor de los dos")
    x = C.rpm_cruce()
    a.plot(x, C.err_m(x) * 100, "o", color="k", ms=3)
    a.annotate(f"{coma(round(x))} min⁻¹", (x, C.err_m(x) * 100), xytext=(8, 6), textcoords="offset points")
    a.set_xlabel("velocidad (min⁻¹)")
    a.set_ylabel("error relativo (%)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "cruce")


# ---------------------------------------------------------------- motor
@grafica
def motor():
    fig, (a, b) = panel(2)
    t = np.linspace(0, 0.03, 3001)
    w, i, _ = C.escalon_motor(t)
    a.plot(t * 1e3, w * 60 / (2 * math.pi), "k")
    a.set_xlabel("t (ms)")
    a.set_ylabel("n (min⁻¹)")
    b.plot(t * 1e3, i, "k")
    b.set_xlabel("t (ms)")
    b.set_ylabel("i (A)")
    b.annotate(f"{coma(round(C.VBUS / C.M['R'], 2))} A = V/R", (0.1, C.VBUS / C.M["R"] * 0.98), xytext=(5, 0.0),
               textcoords="offset points", va="top")
    guardar(fig, "motor")


@grafica
def transferencia():
    fig, (a, b) = panel(2)
    p = C.polos_s()
    a.plot(p.real, p.imag, "x", color="k", ms=5)
    a.set_xscale("symlog", linthresh=10)
    a.set_xlabel("Re s (s⁻¹, escala log)")
    a.set_ylabel("Im s")
    for v, txt in ((p.real.max(), "−1/τₘ"), (p.real.min(), "−1/τₑ")):
        a.annotate(txt, (v, 0), xytext=(0, 8), textcoords="offset points", ha="center")
    a.set_ylim(-1, 1)
    t = np.linspace(0, 0.002, 2001)
    w, _, w1 = C.escalon_motor(t)
    b.plot(t * 1e3, w * 60 / (2 * math.pi), "k", label="2.º orden")
    b.plot(t * 1e3, w1 * 60 / (2 * math.pi), "--", color=G1, label="1.er orden")
    b.set_xlabel("t (ms)")
    b.set_ylabel("n (min⁻¹)")
    b.legend()
    guardar(fig, "transferencia")


@grafica
def zoh():
    fig, (a, b) = panel(2)
    tt = np.linspace(0, 0.006, 600)
    tau = C.tiempos()[1]
    T = 1e-3
    u = np.ones_like(tt)
    a.plot(tt * 1e3, 1 - np.exp(-tt / tau), color=G1, label="ω(t)")
    k = np.arange(0, 7)
    a.plot(k, 1 - np.exp(-k * T / tau), "o", color="k", ms=2.8, label="ω[n] = 1 − aⁿ")
    a.set_xlabel("t (ms)")
    a.set_ylabel("ω / ω∞")
    a.legend()
    Ts = np.linspace(0.05e-3, 10e-3, 200)
    b.plot(Ts * 1e3, np.exp(-Ts / tau), "k")
    b.axvline(1.0, color=G2, lw=0.6)
    b.set_xlabel("T (ms)")
    b.set_ylabel("a = e^(−T/τₘ)")
    guardar(fig, "zoh")


# ---------------------------------------------------------------- PID
@grafica
def pid_euler():
    fig, (a, b) = panel(2)
    t = np.linspace(0, math.pi / 2, 200)
    a.plot(t, np.sin(t), "k")
    n = 5
    tk = np.linspace(0, math.pi / 2, n + 1)
    h = tk[1] - tk[0]
    for k in range(1, n + 1):
        a.fill_between([tk[k - 1], tk[k]], 0, np.sin(tk[k]), color="0.85", edgecolor=G1, lw=0.5)
    a.set_xlabel("t")
    a.set_ylabel("e(t)")
    a.set_title("Euler hacia atrás: rectángulos de altura e[n]", fontsize=7)
    Ts = np.logspace(-3, -0.3, 30)
    eu = [C.integrales(x)[0] for x in Ts]
    b.loglog(Ts, eu, "k")
    b.set_xlabel("paso T")
    b.set_ylabel("error de la integral")
    guardar(fig, "pid-euler")


@grafica
def pid_tustin():
    fig, (a, b) = panel(2)
    t = np.linspace(0, math.pi / 2, 200)
    a.plot(t, np.sin(t), "k")
    tk = np.linspace(0, math.pi / 2, 6)
    for k in range(1, 6):
        a.fill_between([tk[k - 1], tk[k]], [0, 0], [np.sin(tk[k - 1]), np.sin(tk[k])], color="0.85",
                       edgecolor=G1, lw=0.5)
    a.set_xlabel("t")
    a.set_ylabel("e(t)")
    a.set_title("Tustin: trapecios", fontsize=7)
    Ts = np.logspace(-3, -0.3, 30)
    r = np.array([C.integrales(x) for x in Ts])
    b.loglog(r[:, 2], r[:, 0], "k", label="Euler ∝ T")
    b.loglog(r[:, 2], r[:, 1], "--", color="k", label="Tustin ∝ T²")
    b.set_xlabel("paso T")
    b.set_ylabel("error")
    b.legend()
    guardar(fig, "pid-tustin")


@grafica
def derivada_filtrada():
    fig, (a, b) = panel(2)
    w = np.linspace(0.001, math.pi, 400)
    z = np.exp(1j * w)
    a.plot(w / math.pi, np.abs(1 - 1 / z), "k:", label="sin filtro (α = 1)")
    for al, c in ((0.5, "k"), (0.25, G1), (0.125, G2)):
        H = al * (1 - 1 / z) / (1 - (1 - al) / z)
        a.plot(w / math.pi, np.abs(H), color=c, label=f"α = {coma(al)}")
    a.set_xlabel("ω / π")
    a.set_ylabel("|H|")
    a.legend(fontsize=7)
    n = np.arange(0, 16)
    e = (n >= 2).astype(float)
    for al, c in ((1.0, "k"), (0.25, G1)):
        d, out = 0.0, []
        prev = 0.0
        for x in e:
            raw = x - prev
            prev = x
            d += al * (raw - d)
            out.append(d)
        b.step(n, out, where="post", color=c, label=f"α = {coma(al)}")
    b.set_xlabel("muestra n (escalón en n = 2)")
    b.set_ylabel("salida derivada")
    b.legend()
    guardar(fig, "derivada-filtrada")


@grafica
def kp_max():
    fig, (a, b) = panel(2)
    a_, b_, _, _ = C.plano_z()
    kps = np.linspace(0, 22, 200)
    a.plot(kps, a_ - b_ * kps, "k")
    a.axhline(-1, color=G1, ls="--")
    km = C.kp_max()
    a.plot(km, -1, "o", color="k", ms=3)
    a.annotate(f"Kp = {coma(round(km, 1))}", (km, -1), xytext=(-48, 8), textcoords="offset points")
    a.set_xlabel("Kp")
    a.set_ylabel("polo z = a − b·Kp")
    for kp, c in ((5, G1), (15, "k"), (20, G2)):
        p = a_ - b_ * kp
        n = np.arange(0, 12)
        y = (b_ * kp) / (1 - p) * (1 - p ** n)
        b.plot(n, y, "o-", ms=2, color=c, label=f"Kp = {kp}")
    b.set_xlabel("muestra n")
    b.set_ylabel("ω / referencia")
    b.legend(fontsize=7)
    guardar(fig, "kp-max")


@grafica
def jury():
    fig, (a, b) = panel(2)
    kps, kis, Z = C.region(medida="ideal", n=121)
    a.contourf(kps, kis, Z, levels=[0.5, 1.5], colors=["0.85"])
    a.contour(kps, kis, Z, levels=[0.5], colors="k", linewidths=0.6)
    a.plot([2.0], [0.5], "o", color="k", ms=3)
    a.set_xlabel("Kp")
    a.set_ylabel("Ki·T")
    a.set_title("región estable (sombreada)", fontsize=7)
    t = np.linspace(0, 2 * math.pi, 200)
    b.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    for (kp, ki), m in (((1.0, 0.3), "o"), ((2.0, 0.5), "s"), ((8.0, 3.0), "^")):
        p = C.polos_pi(kp, ki)
        b.plot(p.real, p.imag, m, color="k", ms=3, label=f"Kp = {coma(kp)}, KiT = {coma(ki)}")
    b.set_aspect("equal")
    b.set_xlim(-1.15, 1.15)
    b.set_ylim(-1.15, 1.15)
    b.set_xlabel("Re z")
    b.set_ylabel("Im z")
    b.legend(fontsize=7, loc="center left", bbox_to_anchor=(1.0, 0.5))
    guardar(fig, "jury")


@grafica
def antiwindup():
    fig, (a, b) = panel(2)
    for aw, c, ls in ((0, G1, "-"), (1, "k", "-")):
        r = C.lazo_modelo(2.0, 0.5, ref=450, n=40, aw=aw)
        a.plot(r["med"], ls, color=c, label="con antiwindup" if aw else "sin antiwindup")
        b.plot(r["acc"], ls, color=c)
    a.axhline(450, color=G2, ls=":")
    a.set_xlabel("muestra n")
    a.set_ylabel("velocidad (flancos/ms)")
    a.legend(fontsize=7)
    b.axhline(1000, color=G2, ls=":")
    b.set_xlabel("muestra n")
    b.set_ylabel("integrador (unidades de u)")
    guardar(fig, "antiwindup")


@grafica
def zona_muerta():
    fig, (a, b) = panel(2)
    e = np.arange(-25, 26)
    KiT = 0.05
    ki = C.PID.ganancia(KiT)
    a.step(e, (ki * e) >> 12, "k", where="mid", label="(kᵢ·e) >> F")
    a.plot(e, ki * e / 4096, ":", color=G1, label="kᵢ·e / 2ᶠ")
    a.set_xlabel("error e (flancos)")
    a.set_ylabel("incremento del integrador")
    a.legend(fontsize=7)
    kis = np.array([0.02, 0.05, 0.1, 0.2, 0.5])
    ef = [C.error_final_desplazado(k) for k in kis]
    b.loglog(kis, 1 / kis, color=G1, label="cota 1/(Ki·T)")
    b.loglog(kis, np.abs(ef) + 1e-2, "o", color="k", ms=3, label="lazo simulado")
    b.set_xlabel("Ki·T")
    b.set_ylabel("|error final| (flancos)")
    b.legend(fontsize=7)
    guardar(fig, "zona-muerta")


@grafica
def ruido_derivada():
    fig, (a, b) = panel(2)
    al = np.linspace(0.02, 1, 100)
    a.plot(al, C.ruido_derivada(al), "k")
    a.set_xlabel("α = 2^(−FD)")
    a.set_ylabel(r"$\sigma_u\,T\,/\,(K_d\,\sigma_m)$")
    for FD in range(0, 4):
        su, sm = C.ruido_derivada_modelo(FD, n=8000)
        alfa = 2.0 ** -FD
        a.plot(alfa, math.sqrt(max(su ** 2 - 1 / 12, 0)) / (2.0 * sm), "o", color="k", ms=3)
    rng = np.random.default_rng(3)
    n = np.arange(60)
    med = 200 + np.round(rng.normal(0, 2, 60))
    for al, c in ((1.0, G1), (0.25, "k")):
        d, prev, out = 0.0, med[0], []
        for x in med:
            d += al * ((prev - x) * 2.0 - d)
            prev = x
            out.append(d)
        b.plot(n, out, color=c, label=f"α = {coma(al)}")
    b.set_xlabel("muestra n")
    b.set_ylabel("parte D de u (K_d = 2)")
    b.legend(fontsize=7)
    guardar(fig, "ruido-derivada")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
