"""Gráficas pequeñas del capítulo 21: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los
números salen de calculos/cap21.py. Salida: png/21-g-<nombre>.png.
Uso: python figuras/21_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap21 as C  # noqa: E402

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
        if a.get_xscale() == "linear" and not getattr(a, "categorias", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"21-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def pwm():
    """Bits de resolución frente a la frecuencia PWM; y f frente a PRESC."""
    fig, (a, b) = panel()
    f = np.logspace(2, 6, 200)
    for fr, ls, et in ((25e6, ":", "25 MHz"), (100e6, "-", "100 MHz")):
        a.semilogx(f, [C.bits_resolucion(fr, x) for x in f], "k", ls=ls, label=et)
    a.axhline(16, color=G2, lw=0.6)
    a.text(1.5e4, 16.5, "tope: W = 16", fontsize=7, color=G1)
    a.plot([20e3, 20e3], [C.bits_resolucion(25e6, 20e3), C.bits_resolucion(100e6, 20e3)],
           "ko", ms=3)
    a.set_xlabel("frecuencia PWM (Hz)")
    a.set_ylabel("bits de resolución")
    a.set_ylim(0, 18)
    a.legend(loc="lower left")
    p = np.arange(0, 256)
    b.semilogy(p, C.f_pwm(100e6, p, 65535), "k", label="PERIODO = 65 535")
    b.semilogy(p, C.f_pwm(100e6, p, 999), "k--", label="PERIODO = 999")
    b.set_xlabel("PRESC")
    b.set_ylabel("f (Hz) con 100 MHz")
    b.legend(loc="upper right")
    guardar(fig, "pwm")


@grafica
def mux():
    """LUT de un multiplexor n:1 de un bit con LUT4 y LUT6; reparto por bit de 21a."""
    fig, (a, b) = panel()
    n = np.arange(1, 33)
    a.step(n, [C.luts_mux(x, 4) for x in n], "k", where="mid", label="LUT4 (m = 2)")
    a.step(n, [C.luts_mux(x, 6) for x in n], "k--", where="mid", label="LUT6 (m = 4)")
    a.set_xlabel("registros que llegan a un bit, n")
    a.set_ylabel("LUT por bit")
    a.legend(loc="upper left")
    fb = C.fuentes_por_bit()
    bits = np.arange(32)
    b.bar(bits - 0.2, [C.luts_mux(x, 4) if x > 1 else 0 for x in fb], 0.4, color="k",
          label="LUT4")
    b.bar(bits + 0.2, [C.luts_mux(x, 6) if x > 1 else 0 for x in fb], 0.4, color=G2,
          label="LUT6")
    b.set_xlabel("bit de RDATA en 21a")
    b.set_ylabel("LUT")
    b.legend(loc="upper right")
    guardar(fig, "mux")


@grafica
def acceso():
    """Tiempo de una lectura frente a las etapas registradas; los puntos medidos."""
    fig, (a, b) = panel()
    s = np.arange(0, 7)
    cl = int(C.cifras()["ciclos_lectura"])
    for f, ls in ((50e6, ":"), (100e6, "-"), (250e6, "--")):
        a.plot(s, C.t_acceso(0, cl, s, f) * 1e9, "k", ls=ls, marker="o", ms=2,
               label=f"{coma(f / 1e6)} MHz")
    a.set_xlabel("etapas registradas, s")
    a.set_ylabel("lectura (ns)")
    a.legend(loc="upper left")
    c = C.cifras()
    nombres = ["21a\nescribe", "21a\nlee", "puente\nWB", "lw en\n19b"]
    ciclos = [int(c["ciclos_escritura"]), cl, int(c["ciclos_puente_wb"]),
              int(c["ciclos_lw_19b"])]
    b.bar(range(4), ciclos, 0.6, color=["k", "k", G1, G2])
    for i, v in enumerate(ciclos):
        b.text(i, v + 0.3, str(v), ha="center", fontsize=7)
    b.set_xticks(range(4), nombres, fontsize=7)
    b.categorias = True
    b.set_ylabel("ciclos medidos")
    b.set_ylim(0, 13)
    guardar(fig, "acceso")


@grafica
def flujo():
    """Tiempo de mover n palabras con la CPU y con un DMA; el cruce n*."""
    fig, (a, b) = panel()
    t_a = C.ciclos_palabra_cpu() / C.F_SOC
    n = np.arange(1, 41)
    a.plot(n, C.t_registros(n, t_a) * 1e6, "k", label="CPU, registro a registro")
    a.plot(n, C.t_dma(n, t_a) * 1e6, "k--", label="DMA en flujo")
    nc = C.n_cruce(t_a)
    a.plot([nc], [C.t_registros(nc, t_a) * 1e6], "ko", ms=3)
    a.text(nc - 3, C.t_registros(nc, t_a) * 1e6 + 2.5, "n*", fontsize=7)
    a.set_xlabel("palabras, n")
    a.set_ylabel("tiempo (µs) a 50 MHz")
    a.legend(loc="upper left")
    nn = np.logspace(0, 5, 100)
    b.semilogx(nn, C.t_registros(nn, t_a) / C.t_dma(nn, t_a), "k")
    b.axhline(t_a * C.F_SOC, color=G2, lw=0.6)
    b.axhline(1, color=G2, lw=0.6, ls=":")
    b.text(1.5, t_a * C.F_SOC - 4, "asíntota $f\\,t_a$", fontsize=7)
    b.set_xlabel("palabras, n")
    b.set_ylabel("ganancia del DMA")
    guardar(fig, "flujo")


@grafica
def sondeo():
    """Carga de la CPU frente a la latencia media del sondeo; el sondeo de 19b."""
    fig, (a, b) = panel()
    t_s = C.ciclos_sondeo() / C.F_SOC
    for k, ls in ((0.5, "--"), (1, "-"), (2, ":")):
        lat = np.logspace(np.log10(k * t_s * 1.5), -2, 200)
        a.loglog(lat * 1e6, 100 * C.carga_sondeo(lat, k * t_s), "k", ls=ls,
                 label=f"$t_s$ = {coma(round(k * t_s * 1e6, 2))} µs")
    a.set_xlabel("latencia media (µs)")
    a.set_ylabel("carga de la CPU (%)")
    a.legend(loc="upper right")
    tp = np.linspace(2 * t_s, 50e-6, 100)
    b.plot(tp * 1e6, (tp / 2 + t_s) * 1e6, "k", label="media $T_p/2 + t_s$")
    b.fill_between(tp * 1e6, t_s * 1e6, (tp + t_s) * 1e6, color=G2, alpha=0.5, lw=0,
                   label="de $t_s$ a $T_p + t_s$")
    b.set_xlabel("periodo de sondeo $T_p$ (µs)")
    b.set_ylabel("latencia (µs)")
    b.legend(loc="upper left")
    guardar(fig, "sondeo")


@grafica
def compensa():
    """Horas para P familias con el IP de cada fabricante y con un bloque propio."""
    fig, (a, b) = panel()
    p = np.arange(0, 13)
    ip, propio = C.coste_familias(p)
    a.plot(p, ip, "k--", marker="o", ms=2, label="IP del fabricante")
    a.plot(p, propio, "k", marker="s", ms=2, label="bloque propio")
    pc = C.H_DISENO / (C.H_INTEGRA - C.H_PORTA)
    a.plot([pc], [pc * C.H_INTEGRA], "ko", ms=3, mfc="white")
    a.text(pc + 0.6, pc * C.H_INTEGRA - 14, "P*", fontsize=7)
    a.set_xlabel("familias, P")
    a.set_ylabel("horas (ejemplo)")
    a.set_xticks([0, 2, 4, 6, 8, 10, 12])
    a.legend(loc="upper left")
    hd = np.linspace(0, 120, 100)
    for hi, ls, xy in ((4, ":", (64, 27)), (8, "-", (70, 19)), (16, "--", (84, 1.5))):
        b.plot(hd, hd / (hi - C.H_PORTA), "k", ls=ls)
        b.text(*xy, f"$H_i$ = {hi} h", fontsize=7)
    b.set_ylim(0, 30)
    b.set_xticks([0, 30, 60, 90, 120])
    b.set_xlabel("$H_d$, horas de diseño")
    b.set_ylabel("P*")
    guardar(fig, "compensa")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
        print("png/21-g-" + nombre + ".png")
