"""Figuras grandes del capítulo 20: diagramas de bloques, diagramas de tiempos desde las trazas de la
simulación (evidencia/trazas/20a-rafaga.json y 20b-arbitraje.json) y las funciones de cada fórmula central.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt.   Uso: python figuras/20_figuras.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyArrowPatch, Rectangle  # noqa: E402

from calculos import cap20 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.9})
PNG = Path(__file__).resolve().parent / "png"
TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"
FIGURAS = {}
G1, G2 = "0.45", "0.7"


def figura(f):
    FIGURAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre):
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"20-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(ax, x, y, w, h, texto, gris="0.95", **kw):
    ax.add_patch(Rectangle((x, y), w, h, facecolor=gris, edgecolor="k", lw=0.7))
    ax.text(x + w / 2, y + h / 2, texto, ha="center", va="center", **kw)


def flecha(ax, x0, y0, x1, y1, estilo="-|>", ls="-", lw=0.8):
    ax.add_patch(FancyArrowPatch((x0, y0), (x1, y1), arrowstyle=estilo, mutation_scale=7, lw=lw,
                                 color="k", linestyle=ls, shrinkA=0, shrinkB=0))


def lienzo(w, h, xl, yl):
    fig, ax = plt.subplots(figsize=(w, h))
    ax.set_xlim(*xl)
    ax.set_ylim(*yl)
    ax.axis("off")
    fig.subplots_adjust(0, 0, 1, 1)
    return fig, ax


# ------------------------------------------------------------------ los cinco canales
@figura
def canales():
    fig, ax = lienzo(5.2, 2.5, (0, 10.4), (0, 5))
    caja(ax, 0.2, 0.4, 2.0, 4.2, "maestro", "0.9", fontsize=8)
    caja(ax, 8.2, 0.4, 2.0, 4.2, "esclavo", "0.9", fontsize=8)
    filas = [("AW", "AWADDR, AWLEN, AWSIZE,\nAWBURST, AWID", 1, 4.0), ("W", "WDATA, WSTRB, WLAST", 1, 3.25),
             ("B", "BID, BRESP", -1, 2.5), ("AR", "ARADDR, ARLEN, ARSIZE,\nARBURST, ARID", 1, 1.65),
             ("R", "RDATA, RRESP, RLAST, RID", -1, 0.85)]
    for nom, carga, sentido, y in filas:
        x0, x1 = (2.2, 8.2) if sentido > 0 else (8.2, 2.2)
        flecha(ax, x0, y, x1, y, lw=1.1)
        ax.text(2.45, y + 0.12, nom, ha="left", va="bottom", fontsize=8, weight="bold")
        ax.text(5.2, y + 0.12, carga, ha="center", va="bottom", fontsize=7)
    # dependencias que debe respetar el esclavo
    ax.annotate("", xy=(7.6, 2.6), xytext=(7.6, 3.15),
                arrowprops=dict(arrowstyle="-|>", ls="--", lw=0.7, color="k", mutation_scale=6))
    ax.annotate("", xy=(7.85, 2.6), xytext=(7.85, 3.9),
                arrowprops=dict(arrowstyle="-|>", ls="--", lw=0.7, color="k", mutation_scale=6))
    ax.annotate("", xy=(7.6, 0.95), xytext=(7.6, 1.55),
                arrowprops=dict(arrowstyle="-|>", ls="--", lw=0.7, color="k", mutation_scale=6))
    ax.text(5.2, 0.12, "discontinuas: lo que el esclavo espera antes de dar una respuesta",
            ha="center", va="bottom", fontsize=7)
    guardar(fig, "canales")


# ------------------------------------------------------------------ mapa de las ráfagas
@figura
def rafagas():
    fig, axs = plt.subplots(1, 3, figsize=(5.4, 2.1), sharey=True)
    casos = [("INCR", C.AXI.INCR, 0x48), ("WRAP", C.AXI.WRAP, 0x48), ("FIXED", C.AXI.FIXED, 0x48)]
    for ax, (nom, raf, a0) in zip(axs, casos):
        for j, (n, c) in enumerate(((4, "k"), (8, G1), (16, G2))):
            if raf == C.AXI.WRAP:
                a0w = a0
            d = C.AXI.direcciones(a0 if raf != C.AXI.WRAP else a0w, n - 1, 2, raf)
            ax.plot(np.arange(n), d, "o-" if j == 0 else ("s-" if j == 1 else "^-"), color=c, ms=2.2,
                    label=f"n = {n}")
            if raf == C.AXI.WRAP:
                w = C.frontera_wrap(a0w, n, 2)
                ax.plot([-0.5, 15.5], [w, w], color=c, ls=":", lw=0.7)
        ax.set_title(nom, fontsize=7.5)
        ax.set_xlabel("dato k")
        ax.spines[["top", "right"]].set_visible(False)
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    axs[0].set_ylabel("dirección")
    axs[0].set_yticks([0x00, 0x48, 0x80])
    axs[0].set_yticklabels(["0x00", "0x48", "0x80"])
    fig.legend(*axs[0].get_legend_handles_labels(), loc="upper center", ncol=3, fontsize=7,
               bbox_to_anchor=(0.5, 1.0))
    fig.tight_layout(pad=0.3, w_pad=0.8, rect=(0, 0, 1, 0.9))
    guardar(fig, "rafagas")


# ------------------------------------------------------------------ eficiencia con pendientes
@figura
def eficiencia():
    cl, _ = C.c_medido()
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.2), sharey=True)
    n = np.unique(np.round(np.logspace(0, np.log10(256), 60)).astype(int))
    for ax, N in zip(axs, (1, 4)):
        for L, c, ls in ((0, "k", "-"), (8, G1, "-"), (32, G2, "-"), (128, "k", "--")):
            ax.semilogx(n, C.eta(n, cl, L, N), color=c, ls=ls, label=f"L = {L}")
        ax.set_title(f"{N} ráfaga{'s' if N > 1 else ''} pendiente{'s' if N > 1 else ''}", fontsize=7.5)
        ax.set_xlabel("datos por ráfaga n")
        ax.spines[["top", "right"]].set_visible(False)
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        ax.xaxis.set_minor_formatter(plt.NullFormatter())
        ax.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    m = C.medidas_20a()
    axs[0].semilogx([x["n"] for x in m], [x["n"] / x["ciclos_lectura"] for x in m], "o", color="k", ms=2.5,
                    mfc="w", label="20a medido")
    axs[0].set_ylabel("eficiencia η")
    for ax in axs:
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        ax.xaxis.set_minor_formatter(plt.NullFormatter())
    h, l = axs[0].get_legend_handles_labels()
    fig.legend(h, l, loc="upper center", ncol=5, fontsize=7, bbox_to_anchor=(0.5, 1.0))
    fig.tight_layout(pad=0.3, w_pad=0.8, rect=(0, 0, 1, 0.88))
    guardar(fig, "eficiencia")


# ------------------------------------------------------------------ arquitectura de 20a
@figura
def arquitectura_20a():
    fig, ax = lienzo(5.2, 2.6, (0, 10.4), (0, 5.2))
    # escritura
    caja(ax, 0.2, 3.3, 1.4, 1.4, "AW\nW", "0.9")
    caja(ax, 2.2, 3.3, 2.3, 1.4, "máquina W\nLIBRE→DATOS→RESP\nw_dir, w_cnt, w_err", "0.97", fontsize=7)
    caja(ax, 5.1, 3.5, 1.5, 1.0, "siguiente()\neq:direccion", "0.97", fontsize=7)
    caja(ax, 0.2, 2.0, 1.4, 0.9, "B", "0.9")
    # memoria
    caja(ax, 7.1, 1.6, 1.8, 2.6, "BRAM\nPAL × DW\n\nescritura\npor byte\n(WSTRB)", "0.85", fontsize=7)
    # lectura
    caja(ax, 0.2, 0.3, 1.4, 1.4, "AR", "0.9")
    caja(ax, 2.2, 0.3, 2.3, 1.4, "máquina R\nr_ocup, r_pend\nr_dir, r_cnt", "0.97", fontsize=7)
    caja(ax, 5.1, 0.5, 1.5, 1.0, "siguiente()", "0.97", fontsize=7)
    caja(ax, 9.2, 0.3, 1.0, 1.4, "R\nr_q", "0.9")
    flecha(ax, 1.6, 4.0, 2.2, 4.0)
    flecha(ax, 4.5, 4.0, 5.1, 4.0)
    flecha(ax, 6.6, 4.0, 7.1, 3.6)
    flecha(ax, 2.2, 3.5, 1.6, 2.45)
    flecha(ax, 1.6, 1.0, 2.2, 1.0)
    flecha(ax, 4.5, 1.0, 5.1, 1.0)
    flecha(ax, 6.6, 1.0, 7.1, 2.0)
    flecha(ax, 8.9, 2.0, 9.4, 1.7)
    ax.text(8.0, 0.75, "fuera de rango:\nSLVERR y dato 0", ha="center", va="center", fontsize=7)
    ax.text(4.3, 2.55, "r_avanza = ¬RVALID ∨ RREADY", ha="center", va="center", fontsize=7)
    guardar(fig, "arquitectura-20a")


# ------------------------------------------------------------------ diagramas de tiempos
def ondas(traza, salida, filas, desde=0, hasta=None, ancho=5.2, etiquetas=None,
          eje="ciclo de reloj (desde el primer apretón de AW)"):
    """filas: (nombre visible, señal, tipo, bit o None). tipo: bit o bus (valor en hex en cada tramo)."""
    d = json.loads((TRAZAS / f"{traza}.json").read_text(encoding="utf-8"))["datos"]
    n = len(next(iter(d.values())))
    hasta = min(hasta or n, n)
    fig, ax = plt.subplots(figsize=(ancho, 0.2 + 0.24 * (len(filas) + 1)))
    y = 0.0
    for nom, s, tipo, bit in reversed(filas):
        v = d[s][desde:hasta]
        if bit is not None:
            v = [None if x is None else (x >> bit) & 1 for x in v]
        if tipo == "bit":
            xs, ys = [], []
            for k, b in enumerate(v):
                xs += [desde + k, desde + k + 1]
                ys += [y + 0.7 * (b or 0)] * 2
            ax.plot(xs, ys, "k", lw=0.8)
        else:
            k0 = 0
            for k in range(1, len(v) + 1):
                if k == len(v) or v[k] != v[k0]:
                    x0, x1 = desde + k0, desde + k
                    ax.fill([x0 + .08, x0 + .2, x1 - .08, x1 + .08, x1 - .08, x0 + .2],
                            [y + .35, y + .7, y + .7, y + .35, y, y], facecolor="0.92", edgecolor="k", lw=0.5)
                    if v[k0] is not None:
                        txt = (etiquetas or {}).get(s, lambda z: f"{z:x}")(v[k0])
                        ax.text((x0 + x1) / 2, y + .35, txt, ha="center", va="center", fontsize=7)
                    k0 = k
        ax.text(desde - 0.4, y + 0.35, nom, ha="right", va="center", fontsize=7)
        y += 1.0
    ax.set_xlim(desde - 0.2, hasta + 0.2)
    ax.set_ylim(-0.3, y)
    ax.set_yticks([])
    ax.set_xticks(range(desde, hasta + 1, 5))
    for sp in ("left", "right", "top"):
        ax.spines[sp].set_visible(False)
    ax.set_xlabel(eje)
    fig.subplots_adjust(left=0.17, right=0.99, top=0.99, bottom=0.12 if len(filas) > 10 else 0.2)
    guardar(fig, salida)


@figura
def ondas_rafaga():
    filas = [("AWVALID", "awvalid", "bit", None), ("AWREADY", "awready", "bit", None),
             ("AWADDR", "awaddr", "bus", None), ("WVALID", "wvalid", "bit", None),
             ("WREADY", "wready", "bit", None), ("WDATA", "wdata", "bus", None), ("WLAST", "wlast", "bit", None),
             ("BVALID", "bvalid", "bit", None), ("BREADY", "bready", "bit", None),
             ("ARVALID", "arvalid", "bit", None), ("ARREADY", "arready", "bit", None),
             ("ARADDR", "araddr", "bus", None), ("RVALID", "rvalid", "bit", None),
             ("RREADY", "rready", "bit", None), ("RDATA", "rdata", "bus", None), ("RLAST", "rlast", "bit", None)]
    ondas("20a-rafaga", "ondas-rafaga", filas, 0, 20)


@figura
def ondas_arbitraje():
    filas = [("TVALID 0–3", "s_tvalid", "bus", None)] + \
            [(f"TREADY {m}", "s_tready", "bit", m) for m in range(4)] + \
            [("salida TVALID", "m_tvalid", "bit", 0), ("salida TLAST", "m_tlast", "bit", 0),
             ("salida TID", "m_tid", "bus", None)]
    ondas("20b-arbitraje", "ondas-arbitraje", filas, 0, 26,
          etiquetas={"m_tid": lambda z: str(z & 3), "s_tvalid": lambda z: f"{z:04b}"},
          eje="ciclo de reloj (los cuatro maestros piden la salida 0 a la vez)")


# ------------------------------------------------------------------ arquitectura de 20b
@figura
def arquitectura_20b():
    fig, ax = lienzo(5.2, 2.6, (0, 10.4), (0, 5.2))
    for m in range(4):
        y = 4.2 - 1.15 * m
        caja(ax, 0.2, y, 1.3, 0.8, f"maestro {m}", "0.9", fontsize=7)
    for s in range(2):
        y = 3.3 - 2.0 * s
        caja(ax, 4.0, y - 0.1, 1.2, 1.3, f"MUX\n4 a 1\nsalida {s}", "0.97", fontsize=7)
        caja(ax, 2.2, y - 0.1, 1.5, 1.3, f"árbitro {s}\nturno[{s}]\nocupada[{s}]\ndueño[{s}]", "0.85",
             fontsize=7)
        caja(ax, 8.9, y - 0.1, 1.3, 1.3, f"esclavo {s}", "0.9", fontsize=7)
        flecha(ax, 5.2, y + 0.55, 8.9, y + 0.55)
        flecha(ax, 3.7, y + 0.55, 4.0, y + 0.55, ls="--")
    for m in range(4):                      # un bus vertical lleva cada maestro a los dos árbitros
        y = 4.6 - 1.15 * m
        ax.plot([1.5, 1.85], [y, y], "k", lw=0.6)
    ax.plot([1.85, 1.85], [4.6 - 3 * 1.15, 4.6], "k", lw=1.6)
    for ya in (3.85, 1.85):
        flecha(ax, 1.85, ya, 2.2, ya)
    ax.text(7.05, 3.95, "TDATA, TLAST, TID", ha="center", fontsize=7)
    ax.text(7.5, 0.25, "TREADY vuelve por un MUX 2 a 1 hacia cada maestro", ha="center", fontsize=7)
    ax.text(3.0, 0.25, "compartido = 1: un solo árbitro (turno[2])", ha="center", fontsize=7)
    guardar(fig, "arquitectura-20b")


# ------------------------------------------------------------------ arbitraje medido
@figura
def arbitraje():
    mm = C.medidas_20b()["arbitraje"]["medidas"]
    ps = [0.02, 0.04, 0.06, 0.1]
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.2), sharey=True)
    for ax, pol, tit in ((axs[0], "fija", "prioridad fija"), (axs[1], "rotatorio", "turno rotatorio")):
        for i, (c, mk) in enumerate((("k", "o"), (G1, "s"), (G2, "^"), ("0.2", "v"))):
            w = [mm[f"{pol}_p{p}"]["espera_media"][i] for p in ps]
            ax.plot(ps, w, mk + "-", color=c, ms=3, mfc="w" if i == 3 else c, label=f"maestro {i}")
        ax.axhline(C.peor_rotatorio(4, 4), color="k", ls=":", lw=0.7)
        ax.set_title(tit, fontsize=7.5)
        ax.set_xlabel("probabilidad de paquete p")
        ax.spines[["top", "right"]].set_visible(False)
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        ax.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    axs[0].set_ylabel("espera media (ciclos)")
    fig.legend(*axs[0].get_legend_handles_labels(), loc="upper center", ncol=4, fontsize=7,
               bbox_to_anchor=(0.5, 1.0))
    fig.tight_layout(pad=0.3, w_pad=0.8, rect=(0, 0, 1, 0.88))
    guardar(fig, "arbitraje")


if __name__ == "__main__":
    for n in (sys.argv[1:] or FIGURAS):
        FIGURAS[n.replace("-", "_")]()
