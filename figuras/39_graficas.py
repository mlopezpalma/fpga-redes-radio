"""Gráficas pequeñas del capítulo 39: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap39.py, que importa los modelos de hdl/39a-clarke-park, hdl/39b-svpwm y la simulación del lazo.
Salida: png/39-g-<nombre>.png.   Uso: python figuras/39_graficas.py [nombre ...]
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

from calculos import cap39 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
GR = np.linspace(0, 360, 721)
TH = np.radians(GR)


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
    fig.savefig(PNG / f"39-g-{nombre}.png", dpi=300)
    plt.close(fig)


def eje_grados(a, hasta=360):
    a.set_xlim(0, hasta)
    a.set_xticks(range(0, hasta + 1, 60 if hasta > 120 else 15))
    a.set_xlabel("ángulo eléctrico θ (°)")


def trifasico(th, fase=0.0):
    return [np.cos(th + fase - k * 2 * np.pi / 3) for k in range(3)]


# ---------------------------------------------------------------- vector espacial
@grafica
def vector():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.7, 1]})
    for i, (ls, n) in enumerate(zip(("-", "--", ":"), "abc")):
        a.plot(GR, trifasico(TH)[i], color="k" if i == 0 else G1, ls=ls, label=f"$i_{n}$")
    a.axvline(40, color=G2, lw=0.6)
    eje_grados(a)
    a.set_ylabel("corriente / I")
    a.set_ylim(-1.1, 1.75)
    a.legend(loc="upper center", ncol=3)
    t = np.linspace(0, 2 * np.pi, 200)
    b.plot(np.cos(t), np.sin(t), color=G2, lw=0.6)
    th = math.radians(40)
    x0, y0 = 0.0, 0.0
    for k, ia in enumerate(trifasico(th)):   # 2/3·i_k a lo largo del eje de su fase
        ang = k * 2 * math.pi / 3
        dx, dy = 2 / 3 * ia * math.cos(ang), 2 / 3 * ia * math.sin(ang)
        b.annotate("", (x0 + dx, y0 + dy), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.6, "color": G1})
        x0, y0 = x0 + dx, y0 + dy
    b.annotate("", (x0, y0), (0, 0), arrowprops={"arrowstyle": "->", "lw": 1.0})
    b.text(x0 + 0.08, y0 + 0.05, "$\\vec{i}$", fontsize=8)
    for k, n in enumerate("abc"):
        ang = k * 2 * math.pi / 3
        b.plot([0, 1.25 * math.cos(ang)], [0, 1.25 * math.sin(ang)], color=G2, lw=0.5, ls=":")
        b.text(1.4 * math.cos(ang), 1.4 * math.sin(ang), n, ha="center", va="center")
    b.set_aspect("equal")
    b.set_xlim(-1.5, 1.5)
    b.set_ylim(-1.5, 1.5)
    b.set_xticks([])
    b.set_yticks([])
    b.spines[["left", "bottom"]].set_visible(False)
    guardar(fig, "vector")


@grafica
def clarke():
    fig, (a, b) = panel(2)
    for i, (ls, n) in enumerate(zip(("-", "--", ":"), "abc")):
        a.plot(GR, trifasico(TH)[i], color="k" if i == 0 else G1, ls=ls, label=f"$i_{n}$")
    eje_grados(a)
    a.set_ylabel("corriente / I")
    a.set_ylim(-1.1, 1.75)
    a.legend(loc="upper center", ncol=3)
    ia, ib, _ = trifasico(TH)
    b.plot(GR, ia, color="k", label="$i_\\alpha = i_a$")
    b.plot(GR, (ia + 2 * ib) / math.sqrt(3), color=G1, ls="--", label="$i_\\beta$")
    eje_grados(b)
    b.set_ylim(-1.1, 1.75)
    b.legend(loc="upper center", ncol=2)
    guardar(fig, "clarke")


@grafica
def park():
    """iα, iβ y la salida del modelo bit a bit de 39a con un juego que gira."""
    amp, fase = 20000, math.radians(60)
    ths = np.arange(0, 1 << 16, 256)
    ia = np.round(amp * np.cos(2 * np.pi * ths / 65536 + fase)).astype(int)
    ib = np.round(amp * np.cos(2 * np.pi * ths / 65536 + fase - 2 * np.pi / 3)).astype(int)
    dq = np.array([C.CP.clarke_park(int(x), int(y), int(t)) for x, y, t in zip(ia, ib, ths)])
    g = ths * 360 / 65536
    fig, (a, b) = panel(2)
    a.plot(g, ia / 1000, color="k", label="$i_\\alpha$")
    a.plot(g, (ia + 2 * ib) / math.sqrt(3) / 1000, color=G1, ls="--", label="$i_\\beta$")
    eje_grados(a)
    a.set_ylabel("miles de LSB")
    a.set_ylim(-25, 34)
    a.legend(loc="upper center", ncol=2)
    b.plot(g, dq[:, 0] / 1000, color="k", label="$i_d$ (39a)")
    b.plot(g, dq[:, 1] / 1000, color=G1, ls="--", label="$i_q$ (39a)")
    eje_grados(b)
    b.set_ylim(-25, 34)
    b.legend(loc="lower center", ncol=2)
    guardar(fig, "park")


@grafica
def potencia():
    """Potencia instantánea en abc y en αβ con corrientes con quinto armónico."""
    v = trifasico(TH)
    i = [np.cos(TH - 0.5 - k * 2 * np.pi / 3) + 0.2 * np.cos(5 * (TH - k * 2 * np.pi / 3)) for k in range(3)]
    p_abc = sum(vk * ik for vk, ik in zip(v, i))
    al = lambda x: x[0]                                       # noqa: E731
    be = lambda x: (x[0] + 2 * x[1]) / math.sqrt(3)          # noqa: E731
    p_ab = 1.5 * (al(v) * al(i) + be(v) * be(i))
    fig, a = panel(1)
    a.plot(GR, p_abc, color="k", label="$v_a i_a + v_b i_b + v_c i_c$")
    a.plot(GR[::24], p_ab[::24], "o", ms=2.5, mfc="white", mec=G1, label="$\\frac{3}{2}(v_\\alpha i_\\alpha + v_\\beta i_\\beta)$")
    eje_grados(a)
    a.set_ylabel("potencia / (V·I)")
    a.set_ylim(0, 2.2)
    a.legend(loc="upper right", ncol=2)
    guardar(fig, "potencia")


@grafica
def tensiones():
    m = C.MOTOR
    rpm = np.linspace(0, 4500, 200)
    we = rpm * 2 * np.pi / 60 * m["p"]
    fig, a = panel(1)
    for iq, ls in ((0.0, "--"), (C.IQ_REF, "-")):
        vq = m["R"] * iq + we * m["lam"]
        vd = -we * m["L"] * iq
        a.plot(rpm, np.hypot(vd, vq), color="k" if iq else G1, ls=ls, label=f"|v| con $i_q$ = {coma(iq)} A")
    a.axhline(C.VDC / math.sqrt(3), color="k", lw=0.6, ls=":")
    a.axhline(C.VDC / 2, color=G1, lw=0.6, ls=":")
    a.text(100, C.VDC / math.sqrt(3) + 0.4, "$V_{dc}/\\sqrt{3}$ (SVPWM)")
    a.text(100, C.VDC / 2 - 1.6, "$V_{dc}/2$ (seno)")
    a.set_xlabel("velocidad (rpm)")
    a.set_ylabel("tensión de fase (V)")
    a.set_xlim(0, 4500)
    a.set_ylim(0, 20)
    a.legend(loc="lower right")
    guardar(fig, "tensiones")


@grafica
def par():
    beta = np.linspace(-90, 90, 361)
    b = np.radians(beta)
    fig, a = panel(1)
    for xi, ls, et in ((0.0, "-", "imanes en superficie: $L_d = L_q$"),
                       (0.5, "--", "imanes interiores: $L_d - L_q = -\\lambda/(2I)$")):
        # par normalizado: λ·iq + (Ld − Lq)·id·iq con id = −I sen β, iq = I cos β
        t = np.cos(b) + xi * np.sin(b) * np.cos(b)
        a.plot(beta, t, color="k" if xi == 0 else G1, ls=ls, label=et)
        k = np.argmax(t)
        a.plot(beta[k], t[k], "o", ms=3, color="k" if xi == 0 else G1)
    a.set_xlim(-90, 90)
    a.set_xticks(range(-90, 91, 30))
    a.set_xlabel("ángulo de la corriente β (°), $i_d = -I\\,\\sin\\beta$")
    a.set_ylabel("par / ($\\frac{3}{2}p\\lambda I$)")
    a.set_ylim(0, 1.25)
    a.legend(loc="lower center", fontsize=7)
    guardar(fig, "par")


@grafica
def mecanica():
    s = C.simula_foc()
    m = C.MOTOR
    fig, a = panel(1)
    a.plot(s["t"] * 1e3, s["rpm"], color="k", label="simulación del lazo")
    pend = 1.5 * m["p"] * m["lam"] * C.IQ_REF / m["J"] * 60 / (2 * math.pi)   # rpm/s sin rozamiento
    t = np.linspace(C.T_ESCALON, 0.06, 50)
    a.plot(t * 1e3, pend * (t - C.T_ESCALON), color=G1, ls="--", label="$T/J$ con $i_q$ constante")
    a.axhline(C.VDC / math.sqrt(3) / m["lam"] / m["p"] * 60 / (2 * math.pi), color=G1, lw=0.6, ls=":")
    a.set_xlabel("t (ms)")
    a.set_ylabel("velocidad (rpm)")
    a.set_xlim(0, 80)
    a.set_ylim(0, 4000)
    a.legend(loc="lower right")
    guardar(fig, "mecanica")


@grafica
def lazo():
    s = C.simula_foc()
    _, _, wc = C.ganancias_pi()
    t = (s["t"] - C.T_ESCALON) * 1e3
    k = (t > -0.2) & (t < 1.2)
    fig, a = panel(1)
    a.step(t[k], s["iq"][k], where="post", color="k", label="$i_q$ del motor simulado")
    a.plot(t[k], s["iqm"][k], "o", ms=2, mfc="white", mec=G1, label="$i_q$ medida por 39a")
    tt = np.linspace(0, 1.2, 200)
    a.plot(tt, C.IQ_REF * (1 - np.exp(-wc * tt * 1e-3)), color=G1, ls="--",
           label="$1 - e^{-\\omega_c t}$")
    a.set_xlabel("t desde el escalón (ms)")
    a.set_ylabel("$i_q$ (A)")
    a.set_xlim(-0.2, 1.2)
    a.legend(loc="lower right")
    guardar(fig, "lazo")


def hexagono(a, r=2 / 3):
    for k in range(6):
        a1, a2 = k * np.pi / 3, (k + 1) * np.pi / 3
        a.plot([r * np.cos(a1), r * np.cos(a2)], [r * np.sin(a1), r * np.sin(a2)], color="k", lw=0.7)


@grafica
def vectores():
    fig, a = panel(1)
    hexagono(a)
    for k, e in enumerate(C.SV.ESTADOS):
        ang = k * np.pi / 3
        x, y = 2 / 3 * np.cos(ang), 2 / 3 * np.sin(ang)
        a.annotate("", (x, y), (0, 0), arrowprops={"arrowstyle": "->", "lw": 0.8})
        a.text(1.17 * x, 1.17 * y, "".join(map(str, e)), ha="center", va="center", fontsize=7)
        am = ang + np.pi / 6
        a.text(0.42 * np.cos(am), 0.42 * np.sin(am), f"S{k + 1}", ha="center", va="center", color=G1)
    a.plot(0, 0, "o", ms=3, color="k")
    a.text(0, 0.17, "000, 111", fontsize=7, ha="center")
    a.set_aspect("equal")
    a.set_xlim(-1.3, 1.3)
    a.set_ylim(-0.85, 0.85)
    a.set_xticks([])
    a.set_yticks([])
    a.spines[["left", "bottom"]].set_visible(False)
    guardar(fig, "vectores")


@grafica
def tiempos():
    m = 0.8
    vdc = 1 << 15
    r = m * vdc / math.sqrt(3)
    res = np.array([C.SV.sectores(r * math.cos(t), r * math.sin(t))[1:4] for t in TH])
    fig, a = panel(1)
    a.plot(GR, res[:, 0], color="k", label="$T_1/T_s$")
    a.plot(GR, res[:, 1], color=G1, ls="--", label="$T_2/T_s$")
    a.plot(GR, res[:, 2], color="k", ls=":", label="$T_0/T_s$")
    for g in range(60, 360, 60):
        a.axvline(g, color=G2, lw=0.4)
    eje_grados(a)
    a.set_ylabel("fracción del periodo")
    a.set_ylim(0, 1)
    a.legend(loc="upper center", ncol=3)
    guardar(fig, "tiempos")


@grafica
def limite():
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1, 1.6]})
    hexagono(a)
    t = np.linspace(0, 2 * np.pi, 300)
    a.plot(np.cos(t) / math.sqrt(3), np.sin(t) / math.sqrt(3), color="k", ls="--", lw=0.8)
    a.plot(np.cos(t) / 2, np.sin(t) / 2, color=G1, ls=":", lw=0.8)
    a.set_aspect("equal")
    a.set_xlim(-0.75, 0.75)
    a.set_ylim(-0.7, 0.7)
    a.set_xticks([])
    a.set_yticks([])
    a.spines[["left", "bottom"]].set_visible(False)
    g = np.linspace(0, 60, 200)
    alcance = 1 / (math.sqrt(3) * np.cos(np.radians(g - 30)))   # distancia al lado del hexágono / V_dc
    b.plot(g, alcance, color="k", label="borde del hexágono")
    b.axhline(1 / math.sqrt(3), color="k", ls="--", label="$V_{dc}/\\sqrt{3}$: SVPWM")
    b.axhline(0.5, color=G1, ls=":", label="$V_{dc}/2$: seno")
    b.set_xlim(0, 60)
    b.set_xticks(range(0, 61, 15))
    b.set_xlabel("ángulo dentro del sector (°)")
    b.set_ylabel("|v| máximo / $V_{dc}$")
    b.set_ylim(0.45, 0.7)
    b.legend(loc="upper center", fontsize=7)
    guardar(fig, "limite")


@grafica
def cero():
    """En el límite lineal: va (se sale de ±1/2), v0 y va + v0, con 39b bit a bit."""
    vdc = 1 << 15
    r = vdc / math.sqrt(3) * 0.999
    va = np.cos(TH) / math.sqrt(3)
    vb, vc = np.cos(TH - 2 * np.pi / 3) / math.sqrt(3), np.cos(TH + 2 * np.pi / 3) / math.sqrt(3)
    v0 = -(np.maximum(np.maximum(va, vb), vc) + np.minimum(np.minimum(va, vb), vc)) / 2
    ca = np.array([C.SV.comparaciones(round(r * math.cos(t)), round(r * math.sin(t)))[0] for t in TH[::12]])
    fig, a = panel(1)
    a.plot(GR, va, color=G1, ls="--", label="$v_a$")
    a.plot(GR, v0, color=G1, ls=":", label="$v_0$")
    a.plot(GR, va + v0, color="k", label="$v_a + v_0$")
    a.plot(GR[::12], ca / C.M - 0.5, "o", ms=2, mfc="white", mec="k", label="39b: $c_a/2^B - 1/2$")
    a.axhline(0.5, color=G2, lw=0.5)
    a.axhline(-0.5, color=G2, lw=0.5)
    eje_grados(a)
    a.set_ylabel("tensión / $V_{dc}$")
    a.set_ylim(-0.75, 0.75)
    a.legend(loc="upper center", ncol=4, fontsize=7)
    guardar(fig, "cero")


@grafica
def rizado():
    fig, a = panel(1)
    # par instantáneo con fem senoidal y seis pasos: el mejor par de fases en cada sector
    e = trifasico(TH - np.pi / 2)   # fem_k = sen(θ − 120°·k)
    e = np.array(e)
    t6 = (e.max(axis=0) - e.min(axis=0)) / math.sqrt(3)
    a.plot(GR, t6, color="k", label="seis pasos, fem senoidal")
    a.axhline(3 / np.pi, color=G1, ls="--", label=f"media 3/π = {coma(round(3 / np.pi, 3))}")
    a.axhline(1, color=G1, ls=":", label="FOC: constante")
    eje_grados(a)
    a.set_ylabel("par / par de pico")
    a.set_ylim(0.8, 1.05)
    a.legend(loc="lower center", ncol=3, fontsize=7)
    guardar(fig, "rizado")


@grafica
def paso():
    th = np.linspace(-180, 180, 721)
    fig, a = panel(1)
    for phi, ls, c in ((0, "-", "k"), (22.5, "--", G1), (45, ":", "k"), (90, "-.", G1)):
        t = -np.sin(np.radians(th - phi))
        a.plot(th, t, color=c, ls=ls, label=f"φ = {coma(phi)}°")
        a.plot(phi, 0, "o", ms=3, color=c)
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlim(-180, 180)
    a.set_xticks(range(-180, 181, 90))
    a.set_xlabel("ángulo eléctrico del rotor $N_r\\theta$ (°)")
    a.set_ylabel("par / $T_{max}$")
    a.legend(loc="upper right", ncol=4, fontsize=7)
    a.set_ylim(-1.2, 1.4)
    guardar(fig, "paso")


@grafica
def retraso():
    x = np.linspace(0, 0.999, 300)
    micro = 360 / (4 * C.N_R * 16)
    fig, a = panel(1)
    lag = np.degrees(np.arcsin(x)) / C.N_R
    a.plot(x, lag / micro, color="k", label="arcsen$(T_L/T_{max})/N_r$")
    a.plot(x, np.degrees(x) / C.N_R / micro, color=G1, ls="--", label="aproximación lineal")
    a.plot(0.5, math.degrees(math.asin(0.5)) / C.N_R / micro, "o", ms=3, color="k")
    a.set_xlabel("$T_L/T_{max}$")
    a.set_ylabel("retraso (micropasos de 1/16)")
    a.set_xlim(0, 1)
    a.set_ylim(0, 17)
    a.legend(loc="upper left")
    guardar(fig, "retraso")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
        print("ok", nombre)
