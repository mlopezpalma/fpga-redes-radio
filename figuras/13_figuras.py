"""Figuras grandes del capítulo 13: el Zynq UltraScale+ y sus puertos AXI, los cinco canales de AXI, la
arquitectura de 13a y de las tres etapas de 13b, los diagramas de tiempos desde las trazas del banco, el caudal
medido frente a la teoría, el diseño de bloques de la KV260 y los recursos de las partes de AMD (Vivado).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/13-<nombre>.png.
Uso: python figuras/13_figuras.py [nombre ...]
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

from calculos import cap13 as C  # noqa: E402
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


def guardar(fig, nombre):
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"13-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, lw=0.8):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.01,rounding_size=0.05",
                               fc=gris, ec="k", lw=lw))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, lado="arriba", fs=7, doble=False):
    a.annotate("", (x1, y1), (x0, y0), arrowprops=dict(arrowstyle="<|-|>" if doble else "-|>",
                                                       lw=0.7, color="k", shrinkA=0, shrinkB=0))
    if texto:
        dy = 0.08 if lado == "arriba" else -0.08
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center",
               va="bottom" if lado == "arriba" else "top", fontsize=fs)


def lienzo(w, h, xl, yl):
    fig, a = plt.subplots(figsize=(w, h))
    a.set_xlim(0, xl)
    a.set_ylim(0, yl)
    a.axis("off")
    return fig, a


@figura
def zynq():
    fig, a = lienzo(5.4, 3.0, 12, 6.6)
    a.add_patch(plt.Rectangle((0.1, 0.2), 4.7, 6.2, fc="0.93", ec="k", lw=0.8))
    a.text(2.45, 6.0, "PS (procesador)", ha="center", fontsize=7.5, weight="bold")
    caja(a, 0.3, 4.5, 2.1, 1.1, "4 Cortex-A53\n(Linux)", "white", fs=7)
    caja(a, 2.6, 4.5, 2.0, 1.1, "2 Cortex-R5F\n(tiempo real)", "white", fs=7)
    caja(a, 0.3, 3.0, 4.3, 1.0, "interconexión del PS", G2, fs=7)
    caja(a, 0.3, 1.5, 2.1, 1.0, "controlador\nDDR4", "white", fs=7)
    caja(a, 2.6, 1.5, 2.0, 1.0, "USB, Ethernet\nSD, UART", "white", fs=7)
    caja(a, 0.3, 0.4, 4.3, 0.7, "relojes y resets de la PL", "white", fs=7)
    flecha(a, 1.35, 4.5, 1.35, 4.0)
    flecha(a, 3.6, 4.5, 3.6, 4.0)
    flecha(a, 1.35, 3.0, 1.35, 2.5, doble=True)
    a.add_patch(plt.Rectangle((8.3, 0.2), 3.6, 6.2, fc="white", ec="k", lw=0.8))
    a.text(10.1, 6.0, "PL (lógica)", ha="center", fontsize=7.5, weight="bold")
    caja(a, 8.5, 4.3, 3.2, 1.2, "periféricos AXI4-Lite\n(13a: registros)", G2, fs=7)
    caja(a, 8.5, 2.4, 3.2, 1.2, "aceleradores\nAXI-Stream (13b)", G2, fs=7)
    caja(a, 8.5, 0.5, 3.2, 1.2, "DMA\n(maestro AXI4)", "white", fs=7)
    flecha(a, 4.8, 5.1, 8.5, 5.1, "M_AXI_HPM0/1_FPD", fs=7)
    flecha(a, 4.8, 4.6, 8.5, 4.6, "M_AXI_HPM0_LPD", lado="abajo", fs=7)
    flecha(a, 10.1, 2.4, 10.1, 1.7, doble=True)
    a.text(10.2, 2.05, "AXI-Stream", fontsize=7, va="center")
    flecha(a, 8.5, 1.35, 4.8, 1.35, "S_AXI_HP0…3_FPD", fs=7)
    flecha(a, 8.5, 0.85, 4.8, 0.85, "S_AXI_HPC0/1, ACP", lado="abajo", fs=7)
    flecha(a, 4.8, 3.2, 8.5, 3.2, "pl_clk0…3, pl_resetn0", fs=7)
    flecha(a, 8.5, 2.75, 4.8, 2.75, "pl_ps_irq", lado="abajo", fs=7)
    guardar(fig, "zynq")


@figura
def canales():
    fig, a = lienzo(4.8, 2.4, 9.6, 4.8)
    caja(a, 0.2, 0.3, 2.2, 4.2, "maestro\n(el PS)", G2, fs=8)
    caja(a, 7.2, 0.3, 2.2, 4.2, "esclavo\n(13a)", G2, fs=8)
    filas = [("AW: dirección de escritura", 1), ("W: dato y WSTRB", 1), ("B: respuesta (BRESP)", -1),
             ("AR: dirección de lectura", 1), ("R: dato y RRESP", -1)]
    for i, (t, s) in enumerate(filas):
        y = 4.0 - i * 0.8
        x0, x1 = (2.4, 7.2) if s > 0 else (7.2, 2.4)
        flecha(a, x0, y, x1, y)
        a.text(4.8, y + 0.07, t, ha="center", va="bottom", fontsize=7)
        a.text(2.5 if s > 0 else 7.1, y - 0.07, "VALID →" if s > 0 else "← VALID", fontsize=7,
               ha="left" if s > 0 else "right", va="top", color=G1)
        a.text(7.1 if s > 0 else 2.5, y - 0.07, "← READY" if s > 0 else "READY →", fontsize=7,
               ha="right" if s > 0 else "left", va="top", color=G1)
    guardar(fig, "canales")


@figura
def arquitectura_lite():
    fig, a = lienzo(5.4, 3.2, 13.5, 8)
    fs = 7
    caja(a, 0.1, 6.0, 1.9, 1.0, "AW\nawaddr", "white", fs=fs)
    caja(a, 0.1, 4.35, 1.9, 1.3, "W\nwdata\nwstrb", "white", fs=fs)
    caja(a, 2.6, 6.0, 2.0, 1.0, "aw_ok\naw_reg", G2, fs=fs)
    caja(a, 2.6, 4.35, 2.0, 1.3, "w_ok\nw_dato\nw_strb", G2, fs=fs)
    caja(a, 5.3, 4.5, 2.6, 2.5, "escribe:\naw_ok · w_ok\n· ¬bvalid\n\ndecodifica\ny máscara M", "white", fs=fs)
    caja(a, 8.7, 6.0, 1.5, 1.0, "A", G2)
    caja(a, 8.7, 4.5, 1.5, 1.0, "B", G2)
    caja(a, 8.7, 2.6, 2.0, 1.3, "DSP\nA·B + ACC", "0.85", fs=fs)
    caja(a, 11.4, 2.6, 1.6, 1.3, "ACC\nN", G2, fs=fs)
    caja(a, 5.6, 2.7, 2.0, 1.1, "bvalid\nbresp", G2, fs=fs)
    caja(a, 2.6, 0.5, 2.0, 1.0, "AR\naraddr", "white", fs=fs)
    caja(a, 5.3, 0.4, 5.4, 1.2, "multiplexor de lectura\n(ID, A, B, PROD, ACC, N)", "white", fs=fs)
    caja(a, 11.4, 0.4, 2.0, 1.2, "rdata, rresp\nrvalid", G2, fs=fs)
    for y in (6.5, 5.0):
        flecha(a, 2.0, y, 2.6, y)
        flecha(a, 4.6, y, 5.3, y)
        flecha(a, 7.9, y, 8.7, y)
    flecha(a, 9.45, 4.5, 9.45, 3.9)
    flecha(a, 10.7, 3.25, 11.4, 3.25)
    flecha(a, 6.6, 4.5, 6.6, 3.8)
    flecha(a, 6.6, 2.7, 6.6, 2.1)
    a.text(6.75, 2.3, "B", fontsize=fs)
    flecha(a, 4.6, 1.0, 5.3, 1.0)
    flecha(a, 10.7, 1.0, 11.4, 1.0)
    flecha(a, 12.2, 2.6, 10.2, 1.6)
    a.text(0.1, 7.5, "gris: registros (biestables); el producto y la suma van en un DSP", fontsize=7)
    guardar(fig, "arquitectura-lite")


@figura
def arquitectura_skid():
    fig, axs = plt.subplots(1, 3, figsize=(5.4, 1.9))
    titulos = ["MODO 0: espera", "MODO 1: segmentado", "MODO 2: skid"]
    for k, (a, t) in enumerate(zip(axs, titulos)):
        a.set_xlim(0, 4)
        a.set_ylim(0, 3.2)
        a.axis("off")
        a.set_title(t, fontsize=7.5)
        caja(a, 0.9, 1.6, 1.0, 0.8, "y\n(DSP)", "white", fs=7)
        caja(a, 2.3, 1.6, 0.8, 0.8, "dato\nvalid", G2, fs=7)
        flecha(a, 0.1, 2.0, 0.9, 2.0)
        flecha(a, 1.9, 2.0, 2.3, 2.0)
        flecha(a, 3.1, 2.0, 3.9, 2.0)
        a.text(0.1, 2.1, "s", fontsize=7)
        a.text(3.5, 2.1, "m", fontsize=7)
        if k == 0:
            a.text(2.0, 0.6, "s_tready = ¬m_tvalid", ha="center", fontsize=7)
        if k == 1:
            a.annotate("", (0.4, 1.05), (3.6, 1.05), arrowprops=dict(arrowstyle="-|>", lw=0.7, ls="--"))
            a.text(2.0, 0.6, "s_tready = ¬m_tvalid + m_tready", ha="center", fontsize=7)
            a.text(3.6, 1.15, "m_tready", fontsize=7, ha="right", va="bottom")
        if k == 2:
            caja(a, 2.2, 0.35, 1.1, 0.8, "reserva", G2, fs=7)
            flecha(a, 2.1, 2.0, 2.1, 0.75)
            flecha(a, 2.1, 0.75, 2.2, 0.75)
            a.text(2.0, 2.9, "s_tready = ¬r_val", ha="center", fontsize=7)
    fig.tight_layout(pad=0.3)
    guardar(fig, "arquitectura-skid")


@figura
def ondas_lite():
    ondas.dibujar("13a-axi-lite", PNG / "13-ondas-lite.png",
                  [("clk", "reloj"), ("s_axi_awvalid", "bit"), ("s_axi_awready", "bit"),
                   ("s_axi_wvalid", "bit"), ("s_axi_wready", "bit"), ("s_axi_bvalid", "bit"),
                   ("s_axi_bready", "bit"), ("s_axi_arvalid", "bit"), ("s_axi_arready", "bit"),
                   ("s_axi_rvalid", "bit"), ("s_axi_rready", "bit"), ("s_axi_rdata", "bus")],
                  desde=0, hasta=11, formato="d")


@figura
def ondas_espera():
    ondas.dibujar("13b-axis-modo0", PNG / "13-ondas-espera.png",
                  [("clk", "reloj"), ("s_axis_tvalid", "bit"), ("s_axis_tready", "bit"),
                   ("s_axis_tdata", "bus"), ("m_axis_tvalid", "bit"), ("m_axis_tready", "bit"),
                   ("m_axis_tdata", "bus")], formato="d")


@figura
def ondas_skid():
    ondas.dibujar("13b-axis-modo2", PNG / "13-ondas-skid.png",
                  [("clk", "reloj"), ("s_axis_tvalid", "bit"), ("s_axis_tready", "bit"),
                   ("s_axis_tdata", "bus"), ("m_axis_tvalid", "bit"), ("m_axis_tready", "bit"),
                   ("m_axis_tdata", "bus")], formato="d")


@figura
def caudal():
    cq = C.caudal_13b()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.3, 2.3))
    x = np.linspace(0.02, 1, 100)
    xm = [v / 10 for v in range(1, 11)]
    marcas = {"0": ("s", "k", "espera"), "1": ("o", G1, "segmentado"), "2": ("^", "k", "skid")}
    a.plot(x, C.espera_p1(x), "k", lw=0.8)
    a.plot(x, x, color=G1, lw=0.8)
    for m, (mk, col, nom) in marcas.items():
        a.plot(xm, [cq[m][f"1.0_{v}"] for v in xm], mk, color=col, mfc="none", ms=3.5, label=nom)
    a.set_xlabel("q (TREADY del destino), con p = 1")
    a.set_ylabel("datos por ciclo η")
    a.legend(loc="upper left")
    b.plot(x, [C.AXIS.caudal_espera(v, 1.0) for v in x], "k", lw=0.8)
    b.plot(x, x, color=G1, lw=0.8)
    for m, (mk, col, nom) in marcas.items():
        b.plot(xm, [cq[m][f"{v}_1.0"] for v in xm], mk, color=col, mfc="none", ms=3.5)
    b.set_xlabel("p (fuente), con q = 1")
    for ax in (a, b):
        ax.spines[["top", "right"]].set_visible(False)
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        ax.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3)
    guardar(fig, "caudal")


@figura
def bd():
    ev = json.loads((C.EVID / "13a-kv260.json").read_text())
    celdas = dict(ev["celdas"])
    cf = C.cifras()
    fig, a = lienzo(5.4, 2.6, 12, 5.2)

    def nombre(n):
        return f"{n}\n({celdas[n].split(':')[2]})" if n in celdas else n
    sc = next((n for n in celdas if "smartconnect" in celdas[n]), "smartconnect")
    rs = next((n for n in celdas if "proc_sys_reset" in celdas[n]), "rst")
    caja(a, 0.1, 1.6, 2.4, 2.6, nombre("ps"), G2, fs=7)
    caja(a, 5.0, 3.0, 2.4, 1.2, nombre(sc), "white", fs=7)
    caja(a, 5.0, 0.3, 2.4, 1.2, nombre(rs), "white", fs=7)
    caja(a, 9.0, 1.6, 2.9, 2.6, f"mac\n(axi_lite_mac.v,\nmodule reference)\n\n{cf['bd_dir']}\n{cf['bd_rango']}",
         "0.85", fs=7)
    flecha(a, 2.5, 3.6, 5.0, 3.6, "M_AXI_HPM0_FPD", fs=7)
    flecha(a, 7.4, 3.6, 9.0, 3.6, "s_axi", fs=7)
    flecha(a, 2.5, 1.2, 5.0, 1.2, "pl_resetn0", fs=7)
    flecha(a, 2.5, 0.6, 5.0, 0.6, "pl_clk0", fs=7, lado="abajo")
    a.plot([2.5, 2.5], [0.6, 1.6], color="k", lw=0.7)
    a.plot([2.5, 2.5], [1.2, 1.6], color="k", lw=0.7)
    flecha(a, 7.4, 0.9, 9.0, 2.0)
    a.text(8.3, 0.75, "peripheral_reset", fontsize=7, ha="left", va="top")
    guardar(fig, "bd")


@figura
def partes():
    p = json.loads((C.EVID / "13-partes.json").read_text())["partes"]
    orden = [("xc7z010clg400-1", "Z-7010\n(EBAZ4205)"), ("xc7z020clg400-1", "Z-7020\n(PYNQ-Z2)"),
             ("xczu1cg-sbva484-1-e", "ZU1CG\n(ZUBoard)"), ("xck26-sfvc784-2LV-c", "K26\n(Kria)")]
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    claves = [("lut", "LUT", "0.25"), ("ff", "biestables", "0.5"), ("bram36", "BRAM de 36 kbit", "0.75"),
              ("dsp", "DSP", "0.95")]
    x = np.arange(len(orden))
    for i, (k, nom, g) in enumerate(claves):
        v = [int(p[o][k]) for o, _ in orden]
        a.bar(x + (i - 1.5) * 0.2, v, 0.2, color=g, ec="k", lw=0.4, label=nom)
    a.set_yscale("log")
    a.set_xticks(x, [n for _, n in orden])
    a.set_ylabel("recursos (escala logarítmica)")
    a.legend(ncol=4, loc="upper center", bbox_to_anchor=(0.5, 1.15), fontsize=7)
    a.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.3)
    guardar(fig, "partes")


if __name__ == "__main__":
    for n in sys.argv[1:] or FIG:
        FIG[n]()
        print("png/13-" + n.replace("_", "-") + ".png")
