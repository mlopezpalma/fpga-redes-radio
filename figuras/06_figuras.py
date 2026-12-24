"""Figuras grandes del capítulo 6: el flujo, la arquitectura de 06a-barrido, el diagrama de tiempos de su traza
(evidencia/trazas/06a-barrido-pulsacion.json), el recocido del colocador de juguete, la colocación real de nextpnr
en la ECP5 de la Colorlight i5, el camino crítico de cada placa y la Fmax del contador frente a su anchura.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/06-<nombre>.png.
Uso: python figuras/06_figuras.py [nombre ...]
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

from calculos import cap06 as C  # noqa: E402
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
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"06-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.18):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12, fs=7):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=fs)


# ---------------------------------------------------------------- el flujo
@figura
def flujo():
    fig, a = plt.subplots(figsize=(5.5, 3.3))
    a.set_xlim(0, 13.2)
    a.set_ylim(0, 7.2)
    a.axis("off")
    pasos = [("HDL (.v, .vhd)", "", None),
             ("Síntesis", "yosys · synth_design", "lógica genérica: sumadores,\nmultiplexores, registros"),
             ("Mapeo", "synth_ice40/ecp5/gowin", "red de celdas: LUT4,\nFF, CARRY, BRAM, DSP"),
             ("Colocación", "nextpnr · place_design", "cada celda en un sitio"),
             ("Rutado", "nextpnr · route_design", "cada red por cables\ny conmutadores"),
             ("Tiempos", "nextpnr · report_timing", "holgura y Fmax"),
             ("Bitstream", "icepack, ecppack,\ngowin_pack · write_bitstream", ".bin, .bit, .fs"),
             ("Programación", "openFPGALoader · fpgautil", "SRAM (se borra)\no flash (permanece)")]
    y = 6.6
    x0, w = 2.3, 2.2
    for k, (nom, herr, sale) in enumerate(pasos):
        gris = "0.88" if k in (1, 2) else ("0.75" if k in (3, 4, 5) else "white")
        caja(a, x0, y - 0.62, w, 0.62, nom, gris=gris)
        if herr:
            a.text(x0 + w + 0.2, y - 0.31, herr, va="center", fontsize=7)
        if sale:
            a.text(9.4, y - 0.31, sale, va="center", fontsize=7)
        if k < len(pasos) - 1:
            flecha(a, x0 + w / 2, y - 0.62, x0 + w / 2, y - 0.82)
        y -= 0.82
    # restricciones: entran en colocación, rutado y tiempos
    caja(a, 0.12, 2.45, 1.6, 1.6, "Restricciones\n.pcf .lpf .cst\n.xdc .sdc", gris="white", fs=7)
    for yy in (3.67, 2.85, 2.03):
        a.annotate("", (x0, yy), (1.72, 3.25), arrowprops={"arrowstyle": "->", "lw": 0.5, "color": G1})
    a.text(x0 + w + 0.2, 6.85, "herramienta abierta · Vivado", fontsize=7, style="italic")
    a.text(9.4, 6.85, "qué sale", fontsize=7, style="italic")
    guardar(fig, "flujo", comas=False)


# ---------------------------------------------------------------- arquitectura de 06a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5.0)
    a.axis("off")
    a.text(0.0, 3.9, "botón", va="center")
    flecha(a, 0.75, 3.9, 1.0, 3.9)
    registro(a, 1.0, 3.5, 0.8)
    registro(a, 1.45, 3.5, 0.8)
    a.text(1.32, 4.45, "s1  s2", ha="center", fontsize=7)
    a.text(1.32, 3.25, "sincronizador", ha="center", fontsize=7)
    flecha(a, 1.63, 3.9, 2.2, 3.9)
    caja(a, 2.2, 3.4, 2.0, 1.0, "antirrebote\ncr: M bits")
    registro(a, 4.4, 3.5, 0.8)
    a.text(4.49, 4.45, "estable", ha="center", fontsize=7)
    flecha(a, 4.2, 3.9, 4.4, 3.9)
    flecha(a, 4.58, 3.9, 5.2, 3.9)
    caja(a, 5.2, 3.4, 1.7, 1.0, "flanco\nprevio")
    registro(a, 7.1, 3.5, 0.8)
    a.text(7.19, 4.45, "pausa", ha="center", fontsize=7)
    flecha(a, 6.9, 3.9, 7.1, 3.9)
    # divisor
    caja(a, 2.2, 0.8, 2.0, 1.0, "divisor\n⌈log₂ DIV⌉ bits")
    registro(a, 4.4, 0.9, 0.8)
    a.text(4.49, 0.6, "paso", ha="center", fontsize=7)
    flecha(a, 4.2, 1.3, 4.4, 1.3)
    # barrido
    caja(a, 8.0, 1.6, 2.2, 1.6, "barrido\ndesplaza ±1\ny dir")
    registro(a, 10.4, 1.9, 1.0)
    a.text(10.49, 1.6, "led", ha="center", va="top", fontsize=7)
    flecha(a, 7.28, 3.9, 8.6, 3.2)
    flecha(a, 4.58, 1.3, 8.0, 2.0)
    flecha(a, 10.2, 2.4, 10.4, 2.4)
    flecha(a, 10.58, 2.4, 11.4, 2.4)
    a.text(11.45, 2.4, "N_LED", va="center", fontsize=7)
    a.annotate("", (8.0, 2.6), (10.95, 2.6), arrowprops={"arrowstyle": "->", "lw": 0.5, "color": G1,
                                                         "connectionstyle": "arc3,rad=0.5"})
    a.text(2.2, 0.15, "registros en gris; todo con el mismo clk y rst síncrono", fontsize=7, style="italic")
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- diagrama de tiempos
@figura
def ondas_pulsacion():
    ondas.dibujar("06a-barrido-pulsacion", PNG / "06-ondas-pulsacion.png",
                  [("clk", "reloj"), ("rst", "bit"), ("boton", "bit"), ("s2", "bit"), ("cr", "bus"),
                   ("estable", "bit"), ("pausa", "bit"), ("paso", "bit"), ("led", "bus")],
                  desde=0, hasta=36, formato="d")


# ---------------------------------------------------------------- recocido
@figura
def recocido():
    c, t, pos = C.recocido()
    cv, _, _ = C.recocido(voraz=True)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1.6, 1]})
    it = np.arange(len(c))
    a.plot(it, c, "k", label="recocido (Metropolis)")
    a.plot(it, cv, color=G1, ls="--", label="voraz (T = 0)")
    a.axhline(C.recocido_resumen()["minimo_cadena"], color=G2, lw=0.6)
    a.text(2, C.recocido_resumen()["minimo_cadena"] + 2, "cota de la cadena: 15",
           fontsize=7, color="0.3")
    a.set_xlabel("escalón de temperatura")
    a.set_ylabel("coste HPWL")
    a.legend(loc="upper right")
    a2 = a.twinx()
    a2.plot(it, t, color=G2, lw=0.7)
    a2.set_ylabel("T", color="0.4")
    a2.tick_params(axis="y", colors="0.4")
    a2.spines[["top"]].set_visible(False)
    # colocación final
    redes = C.red_juguete()
    for r in redes:
        pts = np.array([pos[k] for k in r])
        col, lw = ("k", 0.8) if len(r) == 2 else (G2, 0.5)
        b.plot(pts[:, 0], pts[:, 1], color=col, lw=lw)
    for k, (x, y) in pos.items():
        b.add_patch(plt.Rectangle((x - 0.3, y - 0.3), 0.6, 0.6, fc="white", ec="k", lw=0.6, zorder=3))
        b.text(x, y, str(k), ha="center", va="center", fontsize=7, zorder=4)
    b.set_xlim(-0.6, 5.6)
    b.set_ylim(-0.6, 5.6)
    b.set_aspect("equal")
    b.set_xticks(range(6))
    b.set_yticks(range(6))
    b.set_xlabel("colocación final", fontsize=7)
    guardar(fig, "recocido")


# ---------------------------------------------------------------- colocación real (nextpnr, ECP5)
@figura
def colocacion():
    arch = C.REPO / ".construccion" / "06a-placas" / "colorlight_i5-rutado.json"
    d = json.loads(arch.read_text())
    mod = next(iter(d["modules"].values()))
    pts = {"lógica (LUT y acarreo)": [], "biestable": [], "E/S": []}
    import re
    for nombre, c in mod["cells"].items():
        bel = c.get("attributes", {}).get("NEXTPNR_BEL", "")
        m = re.match(r"X(\d+)/Y(\d+)/(\S+)", bel)
        if not m:
            continue
        x, y, sitio = int(m.group(1)), int(m.group(2)), m.group(3)
        tipo = c["type"]
        if "FF" in tipo or "FF" in sitio:
            pts["biestable"].append((x, y))
        elif "IO" in tipo or "PIO" in sitio:
            pts["E/S"].append((x, y))
        else:
            pts["lógica (LUT y acarreo)"].append((x, y))
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.6), gridspec_kw={"width_ratios": [1.3, 1]})
    estilos = {"lógica (LUT y acarreo)": ("s", "0.55", 6), "biestable": ("o", "k", 5), "E/S": ("^", "white", 14)}
    for k, v in pts.items():
        if v:
            v = np.array(v)
            m, c, s = estilos[k]
            jit = np.random.default_rng(1).uniform(-0.25, 0.25, v.shape)
            for ax in (a, b):
                ax.scatter(v[:, 0] + jit[:, 0], v[:, 1] + jit[:, 1], marker=m, s=s, c=c, edgecolors="k",
                           linewidths=0.3, label=k)
    a.set_xlim(0, 127)
    a.set_ylim(0, 96)
    a.invert_yaxis()
    a.set_title("toda la ECP5 25K (rejilla de nextpnr)", fontsize=7)
    a.set_xlabel("columna X")
    a.set_ylabel("fila Y")
    a.legend(loc="lower left", fontsize=7, borderaxespad=0.1)
    lg = np.array(pts["lógica (LUT y acarreo)"] + pts["biestable"])
    cx, cy = np.median(lg[:, 0]), np.median(lg[:, 1])
    b.set_xlim(cx - 8, cx + 8)
    b.set_ylim(cy + 8, cy - 8)
    b.set_title("ampliación de la lógica", fontsize=7)
    b.set_xlabel("columna X")
    guardar(fig, "colocacion")


# ---------------------------------------------------------------- camino crítico
@figura
def camino():
    ev = C.leer("06a-placas.json")
    placas = [p for p in ("icebreaker", "colorlight_i5", "tang_nano_20k") if p in ev and "camino" in ev[p]]
    nombres = {"icebreaker": "iCEBreaker\n(iCE40 UP5K)", "colorlight_i5": "Colorlight i5\n(ECP5 25K)",
               "tang_nano_20k": "Tang Nano 20K\n(GW2AR-18)"}
    colores = {"clk-to-q": "k", "logic": "0.55", "routing": "0.85", "setup": "white"}
    etiquetas = {"clk-to-q": "reloj a salida", "logic": "lógica", "routing": "rutado", "setup": "preparación"}
    fig, a = plt.subplots(figsize=(5.2, 1.9))
    vistos = set()
    for i, p in enumerate(placas):
        x = 0.0
        for tipo, t in ev[p]["camino"]:
            lab = etiquetas[tipo] if tipo not in vistos else None
            vistos.add(tipo)
            a.barh(i, t, left=x, color=colores[tipo], edgecolor="k", lw=0.4, label=lab, height=0.55)
            x += t
        a.text(x + 0.2, i, f"{coma(round(x, 2))} ns", va="center", fontsize=7)
    a.set_yticks(range(len(placas)))
    a.set_yticklabels([nombres[p] for p in placas])
    a.invert_yaxis()
    a.set_xlabel("retardo acumulado en el camino crítico (ns)")
    a.legend(loc="lower right", ncol=4, fontsize=7, bbox_to_anchor=(1.0, 1.0))
    guardar(fig, "camino", comas=False)


# ---------------------------------------------------------------- Fmax frente a W
@figura
def fmax_ancho():
    aj = C.ajuste_acarreo()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    marcas = {"ice40": ("o", "iCE40 UP5K"), "ecp5": ("s", "ECP5 25K"), "gowin": ("^", "GW2A-18")}
    ww = np.linspace(2, 66, 100)
    for fam, (m, nom) in marcas.items():
        r = aj[fam]
        a.plot(r["w"], r["t"], m, ms=3.5, mfc="white", mec="k", mew=0.6, label=nom)
        a.plot(ww, r["t0"] + r["tc"] * ww, color=G1, lw=0.6)
        b.plot(r["w"], r["fmax"], m, ms=3.5, mfc="white", mec="k", mew=0.6, label=nom)
        b.plot(ww, 1e3 / (r["t0"] + r["tc"] * ww), color=G1, lw=0.6)
    a.set_xlabel("bits del contador, W")
    a.set_ylabel("1/Fmax (ns)")
    a.legend(loc="upper left", fontsize=7)
    b.set_xlabel("bits del contador, W")
    b.set_ylabel("Fmax (MHz)")
    b.set_ylim(bottom=0)
    guardar(fig, "fmax-ancho")


if __name__ == "__main__":
    for n in (sys.argv[1:] or FIG):
        FIG[n.replace("-", "_")]()
        print("ok", n)
