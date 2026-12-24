"""Figuras grandes del capítulo 21: la descripción única y lo que genera, la arquitectura
de 21a, el periférico en tres sistemas, los diagramas de tiempos desde las trazas del
banco, registros frente a flujo y los recursos.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/21-<nombre>.png.
Uso: python figuras/21_figuras.py [nombre ...]
"""
import json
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

from calculos import cap21 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"
FIG = {}
G1, G2 = "0.45", "0.82"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre):
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"21-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, lw=0.8):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.01,rounding_size=0.05",
                               fc=gris, ec="k", lw=lw))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, doble=False):
    a.annotate("", (x1, y1), (x0, y0), arrowprops=dict(arrowstyle="<|-|>" if doble else "-|>",
                                                       lw=0.7, color="k", shrinkA=0, shrinkB=0))


def lienzo(w, h, xl, yl):
    fig, a = plt.subplots(figsize=(w, h))
    a.set_xlim(0, xl)
    a.set_ylim(0, yl)
    a.axis("off")
    fig.subplots_adjust(0, 0, 1, 1)
    return fig, a


@figura
def flujo_unico():
    """registros.yaml → genera.py → seis salidas, y quién usa cada una."""
    fig, a = lienzo(5.4, 2.9, 12, 6.4)
    caja(a, 0.2, 2.6, 2.2, 1.2, "registros.yaml\n9 registros\n11 campos", G2)
    caja(a, 3.1, 2.6, 1.8, 1.2, "genera.py", "white")
    flecha(a, 2.4, 3.2, 3.1, 3.2)
    salidas = [("rtl/pwm_regs.v", "decodificación AXI4-Lite", "síntesis y banco"),
               ("sw/pwm_regs.h", "desplazamientos y máscaras", "programa en C"),
               ("doc/registros.html", "tabla del mapa", "manual"),
               ("ipxact/pwm_axil.xml", "mapa IEEE 1685-2014", "otras herramientas"),
               ("vivado/registros.tcl", "ipx::add_register …", "IP de Vivado")]
    for k, (f, que, quien) in enumerate(salidas):
        y = 5.4 - 1.15 * k
        caja(a, 5.5, y, 3.4, 0.85, f"{f}\n{que}", "white", fs=7)
        caja(a, 9.5, y + 0.1, 2.3, 0.65, quien, G2, fs=7)
        flecha(a, 4.9, 3.2, 5.5, y + 0.42)
        flecha(a, 8.9, y + 0.42, 9.5, y + 0.42)
    a.text(1.3, 2.25, "la única fuente:\nse edita a mano", ha="center", va="top", fontsize=7)
    a.text(3.95, 2.25, "el banco comprueba\nque todo está al día", ha="center", va="top",
           fontsize=7)
    guardar(fig, "flujo-unico")


@figura
def arquitectura():
    """21a: pwm_regs (generado) y pwm_nucleo (a mano) dentro de pwm_axil."""
    fig, a = lienzo(5.4, 2.8, 13, 6.2)
    a.add_patch(FancyBboxPatch((1.9, 0.3), 9.9, 5.6, boxstyle="round,pad=0.02",
                               fc="none", ec="k", lw=0.6, ls="--"))
    a.text(2.1, 5.6, "pwm_axil", fontsize=7.5, va="top")
    a.text(0.9, 4.65, "AXI4-Lite\nAW W B\nAR R", ha="center", va="center", fontsize=7)
    flecha(a, 0.2, 3.9, 2.4, 3.9, doble=True)
    caja(a, 2.4, 1.0, 3.6, 4.2,
         "pwm_regs (generado)\n\nAW y W → escribe\nWSTRB por byte\n\nCTRL  PERIODO\n"
         "CMP0–3  (rw)\nESTADO.FIN (w1c)\nCUENTA (ro)\n\nAR → RDATA registrado\n"
         "multiplexor de 9 a 1", G2, fs=7)
    caja(a, 7.9, 2.6, 3.4, 2.6,
         "pwm_nucleo (a mano)\n\npreescalado p (8 bits)\ncuenta (16 bits)\n"
         "4 comparadores\npwm_o registrado", "white", fs=7)
    flecha(a, 6.0, 4.4, 7.9, 4.4)
    a.text(6.95, 4.55, "EN PRESC\nPERIODO CMP", ha="center", va="bottom", fontsize=7)
    flecha(a, 7.9, 3.2, 6.0, 3.2)
    a.text(6.95, 3.0, "cuenta\nfin_set", ha="center", va="top", fontsize=7)
    caja(a, 7.9, 0.8, 2.0, 1.0, "irq =\nIRQ_EN · FIN", "white", fs=7)
    flecha(a, 6.0, 1.3, 7.9, 1.3)
    flecha(a, 9.9, 1.3, 12.9, 1.3)
    a.text(12.3, 1.45, "irq", ha="center", va="bottom", fontsize=7)
    flecha(a, 11.3, 3.9, 12.9, 3.9)
    a.text(12.35, 4.05, "pwm_o", ha="center", va="bottom", fontsize=7)
    guardar(fig, "arquitectura")


@figura
def sistemas():
    """El mismo IP con un procesador duro (Kria, DE10-Nano) y con uno blando (LiteX)."""
    fig, a = lienzo(5.4, 3.0, 12, 6.6)
    filas = [("Zynq UltraScale+ PS\n(Cortex-A53, Kria)", "M_AXI_HPM0_FPD", "SmartConnect",
              "AXI4-Lite", "0xA000_0000"),
             ("HPS de la Cyclone V\n(Cortex-A9) o Nios V", "puente ligero", "interconexión\n"
              "de Platform\nDesigner", "AXI4-Lite", "ventana del\npuente ligero"),
             ("VexRiscv en LiteX\n(Colorlight i5)", "Wishbone", "puente\nWishbone→AXI-Lite",
              "AXI4-Lite", "0x9000_0000")]
    for k, (cpu, puerto, ic, bus, base) in enumerate(filas):
        y = 4.9 - 2.1 * k
        caja(a, 0.2, y, 2.8, 1.3, cpu, G2, fs=7)
        caja(a, 5.1, y, 2.3, 1.3, ic, "white", fs=7)
        caja(a, 8.6, y, 1.7, 1.3, "pwm_axil\n(21a)", "white", fs=7)
        flecha(a, 3.0, y + 0.65, 5.1, y + 0.65)
        flecha(a, 7.4, y + 0.65, 8.6, y + 0.65)
        a.text(4.05, y + 0.8, puerto, ha="center", va="bottom", fontsize=7)
        a.text(8.0, y + 0.8, bus, ha="center", va="bottom", fontsize=7)
        a.text(10.45, y + 0.65, base, ha="left", va="center", fontsize=7)
    guardar(fig, "sistemas")


@figura
def ondas_bus():
    """Diagrama de tiempos del banco: escrituras, lecturas, irq y w1c."""
    ondas.dibujar("21a-pwm-axil", PNG / "21-ondas-bus.png",
                  [("clk", "reloj"), ("s_axi_awvalid", "bit"), ("s_axi_wvalid", "bit"),
                   ("s_axi_awready", "bit"), ("s_axi_bvalid", "bit"), ("s_axi_arvalid", "bit"),
                   ("s_axi_rvalid", "bit"), ("s_axi_rdata", "bus"), ("irq", "bit"),
                   ("pwm_o", "bus")], desde=0, hasta=26, ancho_in=5.3)


@figura
def ondas_pwm():
    """Las cuatro salidas desde la traza: PRESC = 2, PERIODO = 9, CMP = 0, 3, 10, 12."""
    d = json.loads((TRAZAS / "21a-pwm-salidas.json").read_text(encoding="utf-8"))
    v = np.array(d["datos"]["pwm_o"])
    n = 90
    fig, ax = plt.subplots(figsize=(5.3, 1.8))
    cmps = [0, 3, 10, 12]
    for i in range(4):
        b = (v[:n] >> i) & 1
        base = 3 - i
        ax.step(np.arange(n + 1), np.r_[b, b[-1]] * 0.7 + base * 1.1, where="post", color="k",
                lw=0.8)
        ax.text(-1.5, base * 1.1 + 0.35, f"pwm_o[{i}]  CMP = {cmps[i]}", ha="right",
                va="center", fontsize=7)
        ax.text(n + 1.5, base * 1.1 + 0.35, f"{coma(round(100 * b.mean()))} %", ha="left",
                va="center", fontsize=7)
    sube = [k for k in range(1, n) if (v[k] >> 1 & 1) and not (v[k - 1] >> 1 & 1)]
    if len(sube) >= 2:
        ax.annotate("", (sube[1], 4.55), (sube[0], 4.55),
                    arrowprops=dict(arrowstyle="<|-|>", lw=0.6, color="k"))
        ax.text((sube[0] + sube[1]) / 2, 4.65, f"{sube[1] - sube[0]} ciclos = (PRESC+1)(PERIODO+1)",
                ha="center", va="bottom", fontsize=7)
    ax.set_xlim(-0.5, n + 0.5)
    ax.set_ylim(-0.2, 5.2)
    ax.set_yticks([])
    for s in ("left", "right", "top"):
        ax.spines[s].set_visible(False)
    ax.set_xlabel("ciclo de reloj (desde el comienzo de la traza)")
    fig.tight_layout(pad=0.3)
    guardar(fig, "ondas-pwm")


@figura
def registro_flujo():
    """Ganancia del DMA frente a n para cuatro costes por palabra de la CPU."""
    fig, ax = plt.subplots(figsize=(5.2, 2.5))
    n = np.logspace(0, 5, 300)
    cpw = C.ciclos_palabra_cpu()
    for ciclos, ls in ((4, ":"), (11, "-."), (cpw, "-"), (100, "--")):
        t_a = ciclos / C.F_SOC
        ax.semilogx(n, C.t_registros(n, t_a) / C.t_dma(n, t_a), "k", ls=ls,
                    label=f"$t_a f$ = {coma(round(ciclos, 1))} ciclos")
        nc = C.n_cruce(t_a)
        ax.plot([nc], [1], "ko", ms=2.5)
    ax.axhline(1, color=G1, lw=0.5)
    ax.text(300, 0.3, "por debajo de 1 gana la CPU", fontsize=7, color=G1)
    ax.set_xlabel("palabras por transferencia, n")
    ax.set_ylabel("$T_{reg}/T_{DMA}$")
    ax.set_yscale("log")
    ax.legend(loc="upper left")
    ax.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.3)
    guardar(fig, "registro-flujo")


@figura
def recursos():
    """LUT en la ECP5: la CPU con su bus y RAM de 19b, el acelerador 19a y el PWM 21a."""
    fig, ax = plt.subplots(figsize=(5.0, 2.0))
    c = C.cifras()
    datos = [("CPU y bus (19b)", int(c["lut_cpu19_ecp5"].replace(" ", ""))),
             ("acelerador 19a", C.recurso("19a-acelerador-wb", "ecp5", "lut")),
             ("PWM 21a", C.recurso("21a-pwm-axil", "ecp5", "lut"))]
    for k, (nom, v) in enumerate(datos):
        if v is None:
            ax.text(40, k, "a sintetizar", va="center", fontsize=7)
        else:
            ax.barh(k, v, 0.6, color=[G1, G2, "k"][k])
            ax.text(v + 20, k, str(int(v)), va="center", fontsize=7)
    ax.set_yticks(range(3), [d[0] for d in datos])
    ax.invert_yaxis()
    ax.set_xlabel("LUT4 en la ECP5 25K (yosys)")
    ax.set_xlim(0, 1800)
    ax.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.3)
    guardar(fig, "recursos")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
        print("png/21-" + nombre.replace("_", "-") + ".png")
