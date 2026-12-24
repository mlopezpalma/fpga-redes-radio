"""Figuras grandes del capítulo 11 (HLS): flujo, planificación, arquitectura, espacio de diseño, estimación frente
a Vivado y diagrama de tiempos. Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt.
Datos: calculos/cap11.py (informes de Vitis HLS y evidencia del banco). Salida: png/11-<nombre>.png.
Uso: python figuras/11_figuras.py [nombre ...]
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

from calculos import cap11 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.frameon": False, "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
REPO = Path(__file__).resolve().parents[1]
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
    fig.savefig(PNG / f"11-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


@figura
def flujo():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12.6)
    a.set_ylim(0, 4.6)
    a.axis("off")
    fs = 7
    caja(a, 0.05, 3.3, 2.2, 0.9, "C++ y pragmas\nfir.cpp", "0.9", fs)
    caja(a, 0.05, 1.7, 2.2, 0.9, "banco en C++\nfir_tb.cpp", "0.9", fs)
    caja(a, 2.8, 3.3, 1.8, 0.9, "csim: compilar\ny ejecutar", "white", fs)
    caja(a, 5.2, 3.3, 3.2, 0.9, "csynth: planificar,\nasignar y ligar", "0.85", fs)
    caja(a, 9.0, 3.3, 3.5, 0.9, "RTL generado\n(Verilog y VHDL)", "white", fs)
    caja(a, 5.2, 1.7, 3.2, 0.9, "cosim: el banco en C++\ncontra el RTL (xsim)", "white", fs)
    caja(a, 9.0, 1.7, 3.5, 0.9, "banco cocotb del libro\ncontra modelo.py", "white", fs)
    caja(a, 9.0, 0.1, 3.5, 0.9, "yosys y nextpnr (8 familias)\ny Vivado (K26)", "white", fs)
    caja(a, 5.2, 0.1, 3.2, 0.9, "exportar IP\n(diseño de bloques)", "white", fs)
    flecha(a, 2.25, 3.75, 2.8, 3.75)
    flecha(a, 2.25, 2.3, 2.8, 3.35)
    flecha(a, 4.6, 3.75, 5.2, 3.75)
    flecha(a, 8.4, 3.75, 9.0, 3.75)
    flecha(a, 10.75, 3.3, 10.75, 2.6)
    flecha(a, 10.75, 1.7, 10.75, 1.0)
    flecha(a, 9.0, 3.45, 8.4, 2.45)
    flecha(a, 2.25, 2.0, 5.2, 2.0, "mismo banco", 0.1)
    flecha(a, 9.0, 0.55, 8.4, 0.55)
    a.text(2.8, 3.15, "¿hace lo que quiero?", fontsize=7, color=G1, va="top")
    a.text(5.2, 3.15, "II, latencia y recursos", fontsize=7, color=G1, va="top")
    guardar(fig, "flujo", comas=False)


@figura
def planificacion():
    """Cuatro iteraciones de s += a[i]·b[i]: lectura (L), producto (×) y suma (+), sin segmentar, con II = 1
    imposible por la recurrencia, y con el II que da la latencia del sumador."""
    fig, axs = plt.subplots(3, 1, figsize=(5.4, 3.3), sharex=True)
    fases = [("L", 1, "white"), ("×", 2, "0.85"), ("+", 4, "0.55")]
    D = sum(d for _, d, _ in fases)
    casos = [("sin segmentar: II = D = 7", D), ("segmentado, II = 1: la suma i+1 no puede empezar", 1),
             ("segmentado, II = λ = 4: la recurrencia manda", 4)]
    for a, (tit, ii) in zip(axs, casos):
        for it in range(4):
            t = it * ii
            for nom, d, g in fases:
                a.add_patch(plt.Rectangle((t, 3 - it), d, 0.8, fc=g, ec="k", lw=0.6))
                a.text(t + d / 2, 3 - it + 0.4, nom, ha="center", va="center", fontsize=7)
                t += d
        if ii == 1:
            for it in range(1, 4):
                x = it * ii + 3
                a.plot([x, x], [3 - it, 3 - it + 0.8], color="k", lw=1.6)
        a.set_ylim(-0.3, 4)
        a.set_yticks([3.4, 2.4, 1.4, 0.4])
        a.set_yticklabels(["i = 0", "i = 1", "i = 2", "i = 3"])
        a.set_title(tit, fontsize=7.5, loc="left")
        a.spines[["top", "right", "left"]].set_visible(False)
        a.tick_params(axis="y", length=0)
    axs[-1].set_xlim(0, 30)
    axs[-1].set_xlabel("ciclo de reloj")
    axs[1].text(16, 2.0, "la suma de i = 1 necesita s de i = 0,\nque aún no existe: no cabe", fontsize=7, color=G1)
    guardar(fig, "planificacion", comas=False)


@figura
def arquitectura():
    fir = C.evidencia("11-hls-fir")
    mods = fir["modulos"]
    n_mac = sum(1 for m in mods if "_mac_" in m)
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12)
    a.set_ylim(0, 5)
    a.axis("off")
    caja(a, 0.1, 2.0, 1.3, 1.0, "regslice\nx (AXIS)", "0.9")
    for k in range(8):
        a.add_patch(plt.Rectangle((1.8 + 0.42 * k, 3.7), 0.32, 0.6, fc="0.6", ec="k", lw=0.6))
    a.text(3.5, 4.5, "línea de retardo: 16 registros de 16 bits (ARRAY_PARTITION complete)", ha="center",
           fontsize=7)
    a.text(5.3, 3.95, "…", fontsize=9)
    flecha(a, 1.4, 2.5, 1.8, 4.0)
    xs = [1.75, 3.4, 5.05, 6.7]
    textos = ["am:\npresuma\ny producto", "mac:\nproducto\ny suma",
              "ama:\npresuma,\nproducto\ny suma", "mul:\nproducto\nsolo"]
    for x, t in zip(xs, textos):
        caja(a, x, 1.6, 1.45, 1.5, t, "0.85", fs=7)
        flecha(a, x + 0.7, 3.7, x + 0.7, 3.1)
    for x in xs[:-1]:
        flecha(a, x + 1.45, 2.35, x + 1.6, 2.35)
    caja(a, 8.5, 1.6, 1.5, 1.5, "suma final,\nredondeo,\nsaturación", "white", fs=7)
    flecha(a, 8.25, 2.35, 8.5, 2.35)
    caja(a, 10.3, 2.0, 1.4, 1.0, "regslice\ny (AXIS)", "0.9")
    flecha(a, 10.0, 2.5, 10.3, 2.5)
    a.text(5.8, 0.9, f"{fir['recursos']['dsp']} DSP según csynth. Los módulos grises los crea Vitis HLS con sus"
           f" registros internos;\nlos de presuma suman dos tomas de igual coeficiente (h[k] = h[15 − k])",
           ha="center", fontsize=7)
    a.text(5.8, 0.2, f"latencia {fir['latencia_ciclos']} ciclos, una muestra por ciclo a {fir['mhz']} MHz",
           ha="center", fontsize=7, color=G1)
    guardar(fig, "arquitectura", comas=False)


@figura
def espacio():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    un = C.unroll()
    for u, ii_s, ii_p, lat_s, lat_p, dsp_s, dsp_p in un:
        a.plot(dsp_s, lat_s, "ko", ms=4, mfc="white")
        a.plot(dsp_p, lat_p, "ks", ms=3.5)
        a.annotate(f"U = {u}", (dsp_p, lat_p), (dsp_p + 0.3, lat_p + 3), fontsize=7)
    a.plot([], [], "ko", mfc="white", label="2 puertos")
    a.plot([], [], "ks", label="partido en U bancos")
    a.set_xlabel("DSP")
    a.set_ylabel("latencia (ciclos)")
    a.set_title("producto escalar entero, M = 64", fontsize=7.5)
    a.legend(fontsize=7)
    a.set_ylim(0, 80)
    pk = C.parciales()
    ks = [k for k, *_ in pk]
    bu = [v["bucles"]["bucle"]["Latency"] for _, _, v in pk]
    tot = [v["latencia_ciclos"] for _, _, v in pk]
    x = np.arange(len(ks))
    b.bar(x, bu, 0.6, color="0.85", ec="k", lw=0.5, label="bucle principal")
    b.bar(x, np.array(tot) - np.array(bu), 0.6, bottom=bu, color="0.45", ec="k", lw=0.5,
          label="reducción y resto")
    b.set_xticks(x)
    b.set_xticklabels([f"K = {k}" for k in ks])
    b.set_ylabel("latencia (ciclos)")
    b.set_title("coma flotante a 300 MHz", fontsize=7.5)
    b.legend(fontsize=7)
    guardar(fig, "espacio", comas=False)


@figura
def estimacion():
    fir = C.evidencia("11-hls-fir")
    e9 = C.evidencia("11-hls-e9")
    ev = {d: json.loads((REPO / "evidencia" / f"{d}.json").read_text())["sintesis"].get("kria", {})
          for d in ("11a-fir-hls", "11-e9-fir-ii2", "11-e10-fir-mano")}
    fig, axs = plt.subplots(1, 3, figsize=(5.4, 2.3))
    nombres = ["11a\nII = 1", "ej. 9\nII = 2", "ej. 10\na mano"]
    for a, rec, tit in zip(axs, ("lut", "ff", "dsp"), ("LUT", "biestables", "DSP")):
        hls = [fir["recursos"][rec], e9["recursos"][rec], np.nan]
        viv = [ev[d].get("recursos", {}).get(rec, np.nan) for d in ev]
        x = np.arange(3)
        a.bar(x - 0.18, hls, 0.36, color="white", ec="k", lw=0.5, label="csynth (estimación)")
        a.bar(x + 0.18, viv, 0.36, color="0.45", ec="k", lw=0.5, label="Vivado (rutado)")
        a.set_xticks(x)
        a.set_xticklabels(nombres, fontsize=7)
        a.set_title(tit, fontsize=7.5)
    fig.legend(*axs[0].get_legend_handles_labels(), loc="lower center", ncol=2, fontsize=7)
    fig.subplots_adjust(bottom=0.3)
    for a in axs:
        a.yaxis.set_major_locator(plt.MaxNLocator(integer=True))
        a.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.4, rect=(0, 0.1, 1, 1))
    fig.savefig(PNG / "11-estimacion.png", dpi=300)
    plt.close(fig)


@figura
def ondas_fir():
    ondas.dibujar("11a-fir-hls-caudal", PNG / "11-ondas.png",
                  [("clk", "reloj"), ("rst", "bit"), ("x_valido", "bit"), ("x_listo", "bit"),
                   ("x_dato", "bus"), ("y_valido", "bit"), ("y_dato", "analogica")],
                  desde=0, hasta=26, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for n in (sys.argv[1:] or FIG):
        FIG[n]()
