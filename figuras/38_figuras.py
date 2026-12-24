"""Figuras grandes del capítulo 38: arquitecturas, espectro del PWM, error de las medidas de velocidad,
motor, estabilidad, lazo cerrado del banco (trazas reales) y diagramas de tiempos.

Uso: python figuras/38_figuras.py [nombre ...]  → png/33-<nombre>.png
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap38 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"38-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- diagramas de bloques
@figura
def sistema():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 13)
    a.set_ylim(0, 5)
    a.axis("off")
    caja(a, 0.2, 3.2, 1.6, 1.0, "divisor:\nmuestra\ncada T")
    caja(a, 2.6, 3.2, 2.0, 1.0, "38b-pid\nPI-D en\ncoma fija", gris="0.9")
    caja(a, 5.6, 3.2, 1.9, 1.0, "38c-pwm\ncentrado y\ntiempo muerto", gris="0.9")
    caja(a, 8.4, 3.2, 1.7, 1.0, "puente H\n(DRV8871)")
    caja(a, 11.0, 3.2, 1.7, 1.0, "motor\n2342S024CR")
    caja(a, 11.0, 0.6, 1.7, 1.0, "encoder\nIE3-1024")
    caja(a, 5.6, 0.6, 1.9, 1.0, "38a-cuadratura\npos, vel, per", gris="0.9")
    flecha(a, 1.8, 3.7, 2.6, 3.7, "en")
    flecha(a, 4.6, 3.7, 5.6, 3.7, "u")
    flecha(a, 7.5, 3.9, 8.4, 3.9, "IN1")
    flecha(a, 7.5, 3.5, 8.4, 3.5, "IN2", dy=-0.3)
    flecha(a, 10.1, 3.7, 11.0, 3.7, "24 V")
    flecha(a, 11.85, 3.2, 11.85, 1.6, "eje")
    flecha(a, 11.0, 1.1, 7.5, 1.1, "A, B")
    a.plot([5.6, 3.6], [1.1, 1.1], "k", lw=0.7)
    flecha(a, 3.6, 1.1, 3.6, 3.2)
    a.text(3.7, 2.2, "med = vel", fontsize=7)
    a.plot([1.0, 1.0, 5.2], [3.2, 2.2, 2.2], "k", lw=0.7, ls=":")
    flecha(a, 5.2, 2.2, 6.55, 1.6)
    a.text(1.1, 2.35, "muestra", fontsize=7)
    a.text(0.2, 4.6, "consigna →", fontsize=7)
    flecha(a, 1.5, 4.65, 3.6, 4.2)
    a.text(6.5, 0.1, "gris: diseños de este capítulo (FPGA); blanco: fuera de la FPGA", ha="center", fontsize=7)
    guardar(fig, "sistema", comas=False)


@figura
def arquitectura_pid():
    fig, a = plt.subplots(figsize=(5.4, 2.7))
    a.set_xlim(0, 13)
    a.set_ylim(0, 6)
    a.axis("off")
    a.text(0.1, 4.6, "cons", fontsize=7)
    a.text(0.1, 3.8, "med", fontsize=7)
    caja(a, 0.9, 3.6, 0.9, 1.3, "−", fs=9)
    flecha(a, 0.6, 4.65, 0.9, 4.65)
    flecha(a, 0.6, 3.85, 0.9, 3.85)
    registro(a, 1.95, 4.1, 0.6)
    a.text(1.75, 5.0, "e", fontsize=7)
    caja(a, 0.9, 1.8, 0.9, 1.3, "−", fs=9)
    a.plot([0.7, 0.7, 0.9], [3.85, 2.2, 2.2], "k", lw=0.7)
    registro(a, 0.95, 0.9, 0.6)
    a.text(0.25, 1.1, "med\nanterior", fontsize=7)
    flecha(a, 1.05, 1.5, 1.05, 1.8)
    registro(a, 1.95, 2.15, 0.6)
    a.text(1.75, 3.1, "de", fontsize=7)
    caja(a, 3.0, 2.4, 1.0, 2.2, "mux", fs=7)
    flecha(a, 2.13, 4.4, 3.0, 4.0)
    flecha(a, 2.13, 2.45, 3.0, 2.9)
    caja(a, 3.0, 0.5, 1.0, 1.4, "mux\nkp ki kd", fs=7)
    caja(a, 4.5, 2.4, 1.2, 2.2, "×\nDSP", gris="0.9", fs=8)
    flecha(a, 4.0, 3.5, 4.5, 3.5)
    a.plot([4.0, 4.3, 4.3], [1.2, 1.2, 2.6], "k", lw=0.7)
    flecha(a, 4.3, 2.6, 4.5, 2.7)
    registro(a, 5.85, 3.2, 0.6)
    a.text(5.75, 3.95, "prod", fontsize=7)
    flecha(a, 5.7, 3.5, 5.85, 3.5)
    for y, txt in ((4.8, "pt = kp·e"), (3.3, "acc += ki·e\n(antiwindup)"), (1.6, "dfil += (kd·de\n − dfil) >> FD")):
        caja(a, 6.8, y - 0.45, 2.2, 1.1, txt, fs=7)
        flecha(a, 6.03, 3.5, 6.8, y + 0.1)
        registro(a, 9.1, y - 0.3, 0.8)
        flecha(a, 9.28, y + 0.1, 9.7, 3.4)
    caja(a, 9.7, 2.8, 1.0, 1.3, "Σ", fs=9)
    caja(a, 11.0, 2.8, 1.3, 1.3, "redondeo\n>> F,\nsatura", fs=7)
    flecha(a, 10.7, 3.45, 11.0, 3.45)
    registro(a, 12.45, 3.15, 0.6)
    flecha(a, 12.63, 3.45, 12.95, 3.45)
    a.text(12.5, 4.0, "u", fontsize=7)
    a.text(6.5, 0.15, "ciclo 0: e y de;  1–3: un producto por ciclo;  4: filtro;  5: u y sat",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-pid", comas=False)


# ---------------------------------------------------------------- PWM
@figura
def espectro_pwm():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    kk = np.linspace(0.01, 24, 600)
    for (c, per), m, col in (((20, 200), "o", "k"), ((50, 200), "s", G1), ((100, 200), "^", "0.25")):
        D = (2 * c - 1) / (2 * per)      # el tiempo muerto mínimo quita un ciclo al pulso
        k, med = C.espectro_modelo(per, c, periodos=16)
        a.plot(kk, np.abs(C.ck_pwm(kk, D)), color=col, lw=0.5, ls=":")
        a.plot(k, med, m, ms=3, color=col, mfc="none" if m != "o" else col, label=f"c/per = {coma(c / per)}")
    a.set_xlabel("armónico k (frecuencia k·f_PWM)")
    a.set_ylabel("|cₖ| (fracción de V)")
    a.set_xlim(-0.5, 24.5)
    a.legend()
    guardar(fig, "espectro-pwm")


@figura
def rizado_f():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    D = np.linspace(0, 1, 201)
    for f, col in ((20e3, "k"), (50e3, "0.3"), (100e3, G1), (200e3, G2)):
        a.plot(D, C.rizado(D, f), color=col, label=f"{coma(f / 1e3)} kHz")
    a.axhline(0.846, color="k", ls="--", lw=0.6)
    a.text(0.02, 0.87, "corriente nominal 0,846 A", fontsize=7)
    a.set_xlabel("ciclo de trabajo D")
    a.set_ylabel("rizado pico a pico (A)")
    a.legend(loc="upper right")
    guardar(fig, "rizado-f")


# ---------------------------------------------------------------- velocidad
@figura
def error_velocidad():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    rpm = np.logspace(1, 4.2, 200)
    for N, col in ((256, G1), (1024, "k")):
        a.loglog(rpm, C.err_m(rpm, N=N) * 100, color=col, label=f"cuenta, N = {N}")
        a.loglog(rpm, C.err_t(rpm, N=N) * 100, color=col, ls="--", label=f"periodo, N = {N}")
    a.set_xlabel("velocidad (min⁻¹)")
    a.set_ylabel("error relativo máximo (%)")
    a.legend(fontsize=7, loc="upper right")
    a.set_title("T = 1 ms, fc = 27 MHz", fontsize=7)
    r = np.array([300, 610, 1200, 2400, 4800, 9600])
    ev, ep = zip(*[C.medida_modelo(x) for x in r])
    rr = np.logspace(2.4, 4.0, 100)
    b.loglog(rr, C.err_m(rr, N=64, T=2e-3) * 100, "k", label="cota por cuenta")
    b.loglog(rr, C.err_t(rr, N=64, fc=2e6) * 100, "k--", label="cota por periodo")
    b.loglog(r, np.array(ev) * 100 + 1e-4, "o", color="k", ms=3, label="modelo de 38a: vel")
    b.loglog(r, np.array(ep) * 100 + 1e-4, "s", color=G1, ms=3, label="modelo de 38a: per")
    b.set_xlabel("velocidad (min⁻¹)")
    b.set_title("modelo: N = 64, T = 2 ms, fc = 2 MHz", fontsize=7)
    b.legend(fontsize=7, loc="lower left")
    guardar(fig, "error-velocidad")


# ---------------------------------------------------------------- motor
@figura
def motor_carga():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    t = np.linspace(0, 0.12, 4001)
    for carga, col in ((1, "k"), (4, "0.35"), (16, G1)):
        w, _, w1 = C.escalon_motor(t, carga=carga)
        a.plot(t * 1e3, w * 60 / (2 * math.pi), color=col, label=f"J × {carga}")
        a.plot(t * 1e3, w1 * 60 / (2 * math.pi), color=col, ls=":", lw=1.2)
    a.set_xlabel("t (ms)")
    a.set_ylabel("n (min⁻¹)")
    a.legend(loc="lower right")
    guardar(fig, "motor-carga")


# ---------------------------------------------------------------- estabilidad
@figura
def region():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    kps, kis, Z = C.region(medida="ideal", n=141)
    _, _, ZM = C.region(medida="M", n=141)
    a.contourf(kps, kis, Z, levels=[0.5, 1.5], colors=["0.88"])
    a.contour(kps, kis, Z, levels=[0.5], colors="k", linewidths=0.7)
    a.contour(kps, kis, ZM, levels=[0.5], colors="k", linewidths=0.9, linestyles="--")
    for kp, ki, m in ((1.0, 0.3, "o"), (2.0, 0.5, "s"), (8.0, 3.0, "^")):
        a.plot(kp, ki, m, color="k", ms=3)
    a.set_xlabel("Kp")
    a.set_ylabel("Ki·T")
    a.set_title("T = 1 ms: muestreada (gris) y por cuenta (- -)", fontsize=7)
    Ts = np.linspace(0.3e-3, 4e-3, 30)
    b.semilogy(Ts * 1e3, [C.kp_max(T=x) for x in Ts], "k", label="velocidad muestreada")
    b.semilogy(Ts * 1e3, [C.kp_max(T=x, medida="M") for x in Ts], "k--", label="medida por cuenta")
    b.set_xlabel("T (ms)")
    b.set_ylabel("Kp máximo (solo P)")
    b.legend(fontsize=7)
    guardar(fig, "region")


# ---------------------------------------------------------------- trazas del banco
def _traza(nombre):
    return json.loads((C.REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text(encoding="utf-8"))


@figura
def lazo_cerrado():
    d = _traza("38b-pid-lazo")
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    for (k, lab), col in zip((("1-0.3", "Kp = 1, KiT = 0,3"), ("2-0.5", "Kp = 2, KiT = 0,5"),
                              ("8-3", "Kp = 8, KiT = 3")), ("k", G1, "0.25")):
        ls = ":" if k == "8-3" else "-"
        a.step(range(len(d[k]["med"])), d[k]["med"], where="post", color=col, ls=ls, label=lab)
        b.step(range(len(d[k]["u"])), d[k]["u"], where="post", color=col, ls=ls)
    a.axhline(200, color=G2, lw=0.6)
    a.set_xlabel("muestra n (T = 1 ms)")
    a.set_ylabel("med (flancos por muestra)")
    a.legend(fontsize=7, loc="lower right")
    b.set_xlabel("muestra n")
    b.set_ylabel("u (de ±1000)")
    a.set_xlim(0, 40)
    b.set_xlim(0, 40)
    guardar(fig, "lazo-cerrado")


@figura
def antiwindup_hdl():
    d = _traza("38b-pid-antiwindup")
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    for k, lab, col in (("aw0", "sin antiwindup", G1), ("aw1", "con antiwindup", "k")):
        a.step(range(len(d[k]["med"])), d[k]["med"], where="post", color=col, label=lab)
        b.step(range(len(d[k]["u"])), d[k]["u"], where="post", color=col)
    a.axhline(450, color=G2, lw=0.6)
    a.set_xlabel("muestra n")
    a.set_ylabel("med (flancos por muestra)")
    a.legend(fontsize=7, loc="lower right")
    b.set_xlabel("muestra n")
    b.set_ylabel("u")
    guardar(fig, "antiwindup-hdl")


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_cuadratura():
    ondas.dibujar("38a-cuadratura-ondas", PNG / "38-ondas-cuadratura.png",
                  [("clk", "reloj"), ("a", "bit"), ("b", "bit"), ("pos", "analogica"), ("sentido", "bit"),
                   ("muestra", "bit"), ("vel", "bus")], desde=0, hasta=96, ancho_in=5.4, formato="d")


@figura
def ondas_pid():
    ondas.dibujar("38b-pid-ondas", PNG / "38-ondas-pid.png",
                  [("clk", "reloj"), ("en", "bit"), ("fase", "bus"), ("prod", "bus"), ("acc", "bus"),
                   ("val", "bit"), ("u", "bus")], desde=0, hasta=16, ancho_in=5.4, formato="d")


@figura
def ondas_pwm():
    ondas.dibujar("38c-pwm-ondas", PNG / "38-ondas-pwm.png",
                  [("clk", "reloj"), ("cnt", "analogica"), ("c_act", "bus"), ("alto", "bit"), ("bajo", "bit"),
                   ("inicio", "bit")], desde=10, hasta=50, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
