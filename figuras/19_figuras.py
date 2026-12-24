"""Figuras grandes del capítulo 19: el SoC de 19b, la arquitectura de 19a, los diagramas de tiempos desde
las trazas del banco, los ciclos medidos por el programa, el reparto del CPI y los recursos por familia.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/19-<nombre>.png.
Uso: python figuras/19_figuras.py [nombre ...]
"""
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

from calculos import cap19 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.78"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre):
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"19-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, lw=0.8):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.01,rounding_size=0.05",
                               fc=gris, ec="k", lw=lw))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, fs=7, doble=False, dy=0.1, ha="center"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops=dict(arrowstyle="<|-|>" if doble else "-|>",
                                                       lw=0.7, color="k", shrinkA=0, shrinkB=0))
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha=ha, va="bottom", fontsize=fs)


def lienzo(w, h, xl, yl):
    fig, a = plt.subplots(figsize=(w, h))
    a.set_xlim(0, xl)
    a.set_ylim(0, yl)
    a.axis("off")
    fig.subplots_adjust(0, 0, 1, 1)
    return fig, a


@figura
def soc():
    """El SoC de 19b: la CPU, el decodificador, los tres esclavos y su mapa de memoria."""
    fig, a = lienzo(5.4, 2.9, 12, 6.4)
    caja(a, 0.2, 3.9, 2.6, 2.1, "PicoRV32\n(picorv32_wb)\nRV32IM\ncontadores", G2)
    caja(a, 0.2, 2.3, 2.6, 1.0, "reloj clk\nreset rst", "white", fs=7)
    flecha(a, 1.5, 3.3, 1.5, 3.9)
    # bus maestro
    a.plot([2.8, 4.2], [4.95, 4.95], "k", lw=2.2)
    a.text(3.5, 5.15, "Wishbone\nclásico\n32 bits", ha="center", va="bottom", fontsize=7)
    caja(a, 4.2, 3.6, 1.9, 2.7, "decodificador\nadr[31:28]\n\nmultiplexor\nde ACK y\ndatos", "white", fs=7)
    esclavos = [(5.1, "RAM 4 KiB (BRAM)\nprograma y datos", "0x0000_0000"),
                (3.4, "acelerador 19a\n8 registros", "0x1000_0000"),
                (1.7, "SALIDA\n(puerto del banco)", "0x2000_0000"),
                (0.2, "resto: ACK y lee 0", "otras")]
    for y, txt, dirc in esclavos:
        caja(a, 7.2, y, 2.7, 1.15, txt, "white" if dirc != "otras" else "0.93", fs=7)
        flecha(a, 6.1, 4.95, 7.2, y + 0.58, doble=True)
        a.text(10.0, y + 0.58, dirc, va="center", fontsize=7, family="DejaVu Sans Mono")
    a.text(4.9, 0.9, "STB solo al esclavo\nque elige la dirección", ha="center", va="center", fontsize=7)
    guardar(fig, "soc")


@figura
def acelerador():
    """Arquitectura de 19a: registros, cuatro multiplicadores, árbol de sumas, ACC y ReLU."""
    fig, a = lienzo(5.4, 2.9, 12, 6.4)
    caja(a, 0.1, 4.2, 1.7, 1.6, "interfaz\nWishbone\n(ACK\nregistrado)", G2, fs=7)
    caja(a, 2.3, 5.0, 1.5, 0.8, "A (4 × int8)", "white", fs=7)
    caja(a, 2.3, 3.8, 1.5, 0.8, "B nuevo", "white", fs=7)
    flecha(a, 1.8, 5.2, 2.3, 5.4)
    flecha(a, 1.8, 4.6, 2.3, 4.2)
    for k in range(4):
        y = 5.7 - 1.0 * k
        caja(a, 4.5, y - 0.35, 1.1, 0.7, f"× {k}\n8 × 8", "white", fs=7)
        flecha(a, 3.8, 4.8, 4.5, y)
        a.plot([5.6, 5.95], [y, y], "k", lw=0.7)
        a.add_patch(plt.Rectangle((5.95, y - 0.25), 0.25, 0.5, fc=G2, ec="k", lw=0.6))
        flecha(a, 6.2, y, 6.7, 4.2)
    a.text(6.6, 5.7, "p0…p3\n16 bits", ha="left", va="center", fontsize=7)
    caja(a, 6.7, 3.6, 1.2, 1.2, "Σ\n18 bits", "white")
    caja(a, 8.3, 3.6, 1.2, 1.2, "+\n32 bits", "white")
    flecha(a, 7.9, 4.2, 8.3, 4.2)
    a.add_patch(plt.Rectangle((9.8, 3.6), 0.35, 1.2, fc=G2, ec="k", lw=0.6))
    a.text(9.97, 3.35, "ACC", ha="center", va="top", fontsize=7)
    flecha(a, 9.5, 4.2, 9.8, 4.2)
    a.plot([10.15, 10.4, 10.4, 8.9, 8.9], [4.2, 4.2, 3.0, 3.0, 3.6], "k", lw=0.7)
    caja(a, 10.0, 1.3, 1.9, 1.2, ">>> DESPL\nReLU, sat. 127\n→ RES", "white", fs=7)
    flecha(a, 10.4, 3.0, 10.9, 2.5)
    a.text(5.1, 1.6, "etapa 1:\nproductos", ha="center", fontsize=7)
    a.text(9.0, 2.2, "etapa 2:\nacumula", ha="center", fontsize=7)
    caja(a, 0.1, 0.3, 7.4, 1.1, "lectura registrada: ID, A, B, ACC, N, DESPL o RES → wb_dat_o",
         "0.93", fs=7)
    a.text(8.0, 0.75, "gris: biestables", fontsize=7)
    guardar(fig, "acelerador")


@figura
def ondas_acelerador():
    """Diagrama de tiempos de 19a desde la traza: escritura de A y B, lectura de ACC, más pares."""
    ondas.dibujar("19a-acelerador-bus", PNG / "19-ondas-acelerador.png",
                  [("clk", "reloj"), ("wb_stb_i", "bit"), ("wb_we_i", "bit"), ("wb_adr_i", "bus"),
                   ("wb_dat_i", "bus"), ("wb_ack_o", "bit"), ("p_val", "bit"), ("acc", "bus"),
                   ("wb_dat_o", "bus")], desde=2, hasta=17, ancho_in=5.2)


@figura
def ondas_soc():
    """Diagrama de tiempos del bus de la CPU en 19b: una vuelta del bucle con el acelerador."""
    acc = C.accesos()
    i0 = next(a[0] for a in acc if a[1] == 0x1000_0008)
    ondas.dibujar("19b-soc-bus", PNG / "19-ondas-soc.png",
                  [("clk", "reloj"), ("wb_stb", "bit"), ("wb_we", "bit"), ("wb_ack", "bit"),
                   ("wb_adr", "bus"), ("wb_dat_w", "bus")],
                  desde=i0 - 6, hasta=i0 + 40, ancho_in=5.4)


@figura
def ciclos():
    """Ciclos por neurona medidos con rdcycle y la ganancia, frente a la talla n."""
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    n, cs, _, ch, _ = C.medidas()
    a_s, b_s, a_h, b_h = C.ajuste()
    x = np.logspace(np.log10(2), np.log10(400), 100)
    a.loglog(x, a_s + b_s * x, "k-", lw=0.7)
    a.loglog(x, a_h + b_h * x, "k--", lw=0.7)
    a.loglog(n, cs, "ko", ms=3.5, label=f"software: {coma(round(a_s))} + {coma(round(b_s, 1))}·n")
    a.loglog(n, ch, "s", mfc="white", mec="k", ms=3.5,
             label=f"con 19a: {coma(round(a_h))} + {coma(round(b_h, 2))}·n")
    a.set_xlabel("elementos n")
    a.set_ylabel("ciclos por producto escalar")
    a.legend(loc="upper left", fontsize=7)
    a.set_xticks(n)
    a.set_xticklabels([str(v) for v in n])
    a.minorticks_off()
    xx = np.logspace(0, 4, 200)
    b.semilogx(xx, C.ganancia(xx, a_s, b_s, a_h, b_h), "k-", lw=0.8)
    b.semilogx(n, cs / ch, "ko", ms=3.5)
    b.axhline(b_s / b_h, color=G1, ls="--", lw=0.8)
    b.axhline(1, color=G2, lw=0.6)
    neq = (a_h - a_s) / (b_s - b_h)
    b.axvline(neq, color=G2, lw=0.6)
    b.text(neq * 1.15, 0.6, "n*", fontsize=7)
    b.text(1.2, b_s / b_h + 0.1, f"$S_\\infty = b_s/b_h$ = {coma(round(b_s / b_h, 2))}", fontsize=7)
    b.set_ylim(0.4, 3.6)
    b.set_xlabel("elementos n")
    b.set_ylabel("ganancia S")
    for ax in (a, b):
        ax.spines[["top", "right"]].set_visible(False)
    b.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    guardar(fig, "ciclos")


@figura
def cpi():
    """Reparto de los ciclos de cada bucle: CPI del README, Δ por acceso y lo que queda."""
    fig, a = plt.subplots(figsize=(5.2, 1.9))
    _, b_s, _, b_h = C.ajuste()
    dl = C.delta_bus()
    filas = [("bucle con 19a\n(8 instrucciones,\n4 elementos)", sum(C.CPI_README[x] for x in C.BUCLE_HW),
              12 * dl, 4 * b_h),
             ("bucle en software\n(7 instrucciones,\n1 elemento)", sum(C.CPI_README[x] for x in C.BUCLE_SW),
              9 * dl, b_s)]
    for k, (nom, base, bus, med) in enumerate(filas):
        resto = med - base - bus
        a.barh(k, base, color="white", ec="k", lw=0.6)
        a.barh(k, bus, left=base, color=G2, ec="k", lw=0.6)
        a.barh(k, resto, left=base + bus, color="0.3", ec="k", lw=0.6)
        a.text(base / 2, k, f"{base}", ha="center", va="center", fontsize=7)
        a.text(base + bus / 2, k, f"{bus}", ha="center", va="center", fontsize=7)
        a.text(med + 1, k, f"medido {coma(round(med, 1))}", va="center", fontsize=7)
    a.set_yticks([0, 1])
    a.set_yticklabels([f[0] for f in filas], fontsize=7)
    a.set_xlim(0, 95)
    a.set_xlabel("ciclos por iteración")
    a.barh(0, 0, color="white", ec="k", lw=0.6, label="CPI del README")
    a.barh(0, 0, color=G2, ec="k", lw=0.6, label=f"bus: Δ = {dl} por acceso")
    a.barh(0, 0, color="0.3", ec="k", lw=0.6, label="resto (mul, saltos)")
    a.legend(loc="upper center", bbox_to_anchor=(0.5, 1.25), ncol=3, fontsize=7)
    a.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.3)
    guardar(fig, "cpi")


@figura
def recursos():
    """LUT y biestables del acelerador 19a y del SoC 19b en cada familia (yosys y Vivado)."""
    fams = ["ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus", "kria"]
    nombres = ["iCE40", "ECP5", "Gowin", "AMD\n(yosys)", "Intel", "Efinix", "Gate-\nMate", "Nexus",
               "Kria\n(Vivado)"]
    sa, sb = C.sintesis("19a-acelerador-wb"), C.sintesis("19b-soc-picorv32")
    lut_a = [sa[f]["recursos"]["lut"] if f in sa else 0 for f in fams]
    lut_b = [sb[f]["recursos"]["lut"] if f in sb and "recursos" in sb[f] else 0 for f in fams]
    fig, a = plt.subplots(figsize=(5.4, 2.1))
    x = np.arange(len(fams))
    a.bar(x - 0.2, lut_b, 0.4, color="white", ec="k", lw=0.6, label="SoC 19b (CPU + RAM + 19a)")
    a.bar(x + 0.2, lut_a, 0.4, color=G1, ec="k", lw=0.6, label="acelerador 19a solo")
    a.set_xticks(x)
    a.set_xticklabels(nombres, fontsize=7)
    a.set_ylabel("LUT")
    a.legend(loc="upper left", fontsize=7)
    a.spines[["top", "right"]].set_visible(False)
    a.yaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:,.0f}".replace(",", " ")))
    fig.tight_layout(pad=0.3)
    guardar(fig, "recursos")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre.replace("-", "_")]()
