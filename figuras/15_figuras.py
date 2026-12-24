"""Figuras grandes del capítulo 15: la celda de la iCE40 y la porción de la ECP5, la cadena abierta por dentro, el
mapa de mosaicos de la iCE40 UP5K con los bits de 15a, las pasadas de synth_ice40, el fuzzer de juguete, la
arquitectura de 15a-histograma, su diagrama de tiempos y las cuentas perdidas sin anticipación.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/15-<nombre>.png.
Uso: python figuras/15_figuras.py [nombre ...]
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

from calculos import cap15 as C  # noqa: E402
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
    fig.savefig(PNG / f"15-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.18):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12, fs=7, color="k"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7, "color": color})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=fs)


# ---------------------------------------------------------------- celda de la iCE40 y porción de la ECP5
@figura
def celdas():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.5, 2.7), gridspec_kw={"width_ratios": [1, 1.25]})
    for ax in (a, b):
        ax.set_xlim(0, 6)
        ax.set_ylim(0, 6.4)
        ax.axis("off")
    # iCE40: PLB de 8 celdas, cada una LUT4 + acarreo + FF
    a.text(3.0, 6.2, "iCE40: PLB = 8 celdas lógicas", ha="center", fontsize=7.5, weight="bold")
    for k in range(8):
        y = 5.45 - k * 0.68
        a.text(0.25, y + 0.25, "4", ha="right", va="center", fontsize=7)
        flecha(a, 0.3, y + 0.25, 0.5, y + 0.25)
        caja(a, 0.5, y, 1.2, 0.5, "LUT4", gris="0.92", fs=7)
        flecha(a, 1.7, y + 0.25, 2.1, y + 0.25)
        registro(a, 2.1, y + 0.05, 0.4, w=0.28)
        flecha(a, 2.38, y + 0.25, 2.9, y + 0.25)
        caja(a, 3.6, y + 0.05, 1.1, 0.4, "acarreo", gris="white", fs=7)
        if k < 7:
            flecha(a, 4.15, y + 0.05, 4.15, y - 0.23)
    a.plot([2.65, 2.65], [0.45, 5.95], color=G1, lw=0.5)
    a.text(4.85, 5.7, "cadena\nde acarreo", fontsize=7, va="top")
    a.text(4.85, 2.4, "entradas\nI1 e I2\nde la LUT", fontsize=7, va="top")
    a.text(3.0, 0.1, "reloj, habilitación y reset comunes al PLB", ha="center", fontsize=7, style="italic")
    # ECP5: PFU de 4 porciones, cada una 2 LUT4 + acarreo de 2 bits + 2 FF
    b.text(3.0, 6.2, "ECP5: PFU = 4 porciones (slices)", ha="center", fontsize=7.5, weight="bold")
    for k in range(4):
        y = 4.75 - k * 1.38
        b.add_patch(plt.Rectangle((0.5, y - 0.1), 4.4, 1.22, fc="none", ec=G1, lw=0.5, ls="--"))
        caja(b, 0.75, y + 0.55, 1.1, 0.45, "LUT4", gris="0.92", fs=7)
        caja(b, 0.75, y + 0.02, 1.1, 0.45, "LUT4", gris="0.92", fs=7)
        caja(b, 2.1, y + 0.02, 1.1, 0.98, "CCU2\n2 bits", fs=7)
        registro(b, 3.55, y + 0.6, 0.38, w=0.26)
        registro(b, 3.55, y + 0.07, 0.38, w=0.26)
        b.text(5.0, y + 0.5, f"porción {k}" + ("\n+ RAM 16×4" if k < 2 else ("\ncontrol RAM" if k == 2 else "")),
               va="center", fontsize=7)
    b.text(3.0, 0.1, "LUT de 5 y de 6 con los multiplexores PFUMX y L6MUX", ha="center", fontsize=7,
           style="italic")
    guardar(fig, "celdas", comas=False)


# ---------------------------------------------------------------- la cadena abierta por dentro
@figura
def cadena():
    fig, a = plt.subplots(figsize=(5.5, 3.0))
    a.set_xlim(0, 13)
    a.set_ylim(0, 7)
    a.axis("off")
    fila = 5.2
    pasos = [("HDL", 0.1, 1.4), ("yosys\nsynth_ice40\nsynth_ecp5", 1.9, 2.1), ("red .json", 4.4, 1.6),
             ("nextpnr\n-ice40 / -ecp5", 6.4, 2.0), (".asc /\n.config", 8.8, 1.5), ("icepack\necppack", 10.6, 1.5)]
    for nom, x, w in pasos:
        gris = "0.85" if nom.startswith(("yosys", "nextpnr", "icepack")) else "white"
        caja(a, x, fila, w, 1.2, nom, gris=gris, fs=7)
    for (n0, x0, w0), (n1, x1, w1) in zip(pasos, pasos[1:]):
        flecha(a, x0 + w0, fila + 0.6, x1, fila + 0.6)
    flecha(a, 12.1, fila + 0.6, 12.9, fila + 0.6)
    a.text(12.5, fila + 0.95, ".bin\n.bit", ha="center", fontsize=7)
    # bases de datos
    caja(a, 5.6, 2.4, 3.6, 1.3, "base de datos del chip\n(chipdb: mosaicos, cables,\nconmutadores y tiempos)",
         gris="0.95", fs=7)
    flecha(a, 7.4, 3.7, 7.4, fila)
    flecha(a, 9.2, 3.05, 11.3, fila)
    caja(a, 0.2, 2.4, 4.2, 1.3, "bibliotecas de celdas\ncells_sim.v, brams.txt,\nabc9_model.v", gris="0.95", fs=7)
    flecha(a, 2.9, 3.7, 2.9, fila)
    # fuzzing
    caja(a, 5.6, 0.2, 3.6, 1.4, "IceStorm · Trellis · Oxide\nfuzzers: diseños mínimos\n+ herramienta del fabricante",
         gris="white", fs=7)
    flecha(a, 7.4, 1.6, 7.4, 2.4)
    caja(a, 10.0, 0.2, 2.9, 1.4, "iCEcube2,\nDiamond, Radiant\n(bitstreams cerrados)", fs=7)
    flecha(a, 10.0, 0.9, 9.2, 0.9)
    a.text(0.2, 1.0, "gris oscuro: programas;\ngris claro: datos de los que\ndependen; abajo, de dónde\nsalen esos datos",
           fontsize=7, style="italic", va="center")
    guardar(fig, "cadena", comas=False)


# ---------------------------------------------------------------- mapa de mosaicos de la UP5K
@figura
def mapa():
    m = C.MOS
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.5, 3.0), gridspec_kw={"width_ratios": [1, 0.9]})
    tonos = {"logic": "0.93", "ramb": "0.55", "ramt": "0.55", "io": "0.8", "dsp0": "0.3", "dsp1": "0.3",
             "dsp2": "0.3", "dsp3": "0.3", "ipcon": "0.7"}
    for t in m:
        a.add_patch(plt.Rectangle((t["x"], t["y"]), 1, 1, fc=tonos.get(t["tipo"], "1"), ec="white", lw=0.3))
        if t["unos"] > 0 and t["tipo"] != "io":
            a.plot(t["x"] + 0.5, t["y"] + 0.5, "k.", ms=2.2)
    xs = [t["x"] for t in m]
    ys = [t["y"] for t in m]
    a.set_xlim(min(xs) - 0.5, max(xs) + 1.5)
    a.set_ylim(min(ys) - 0.5, max(ys) + 1.5)
    a.set_aspect("equal")
    a.set_xlabel("x (columna de mosaicos)")
    a.set_ylabel("y (fila)", labelpad=1)
    for nom, g in [("lógica", "0.93"), ("E/S", "0.8"), ("BRAM", "0.55"), ("DSP", "0.3"), ("IP fija", "0.7")]:
        a.add_patch(plt.Rectangle((0, 0), 0, 0, fc=g, ec="k", lw=0.3, label=nom))
    a.plot([], [], "k.", ms=3, label="con bits de 15a")
    a.legend(loc="upper left", bbox_to_anchor=(1.0, 1.0), fontsize=7, handlelength=1)
    # anchura de cada tipo y bits totales
    tipos = C.TIPOS
    nombres = [t[0] for t in tipos]
    bits = [t[1] for t in tipos]
    b.barh(range(len(tipos)), bits, color="0.6", ec="k", lw=0.4)
    for k, t in enumerate(tipos):
        b.text(t[1], k, f"  {t[2]} × 16 × {t[3]}", va="center", fontsize=7)
    b.set_yticks(range(len(tipos)))
    b.set_yticklabels(nombres)
    b.set_xlabel("bits de configuración (miles)")
    b.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: coma(v / 1000)))
    b.set_xlim(0, max(bits) * 1.9)
    b.invert_yaxis()
    guardar(fig, "mapa", comas=False)


# ---------------------------------------------------------------- pasadas de synth_ice40
@figura
def pasadas():
    p = C.PASADAS
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    x = np.arange(len(p))
    a.semilogy(x, [max(e["celdas"], 1) for e in p], "ko-", ms=3)
    ram_vista = False
    for k, e in enumerate(p):
        texto = e["resumen"]
        if "SB_RAM40_4K" in e["por_tipo"] and not ram_vista:
            texto = f"{e['por_tipo']['SB_RAM40_4K']} RAM40\n" + texto.split("\n")[0]
            ram_vista = True
        elif e["etapa"] not in ("begin", "coarse", "map_gates", "map_luts", "check"):
            continue
        a.text(k, max(e["celdas"], 1) * 1.35, texto, ha="center", fontsize=7)
    a.set_xticks(x)
    a.set_xticklabels([e["etapa"] for e in p], rotation=30, ha="right")
    a.set_ylabel("celdas tras la etapa")
    a.set_ylim(top=max(e["celdas"] for e in p) * 12)
    a.set_xlim(-0.6, len(p) - 0.4)
    guardar(fig, "pasadas", comas=False)


# ---------------------------------------------------------------- fuzzer de juguete
@figura
def fuzz():
    f = C.FUZZ
    K = np.arange(1, f["K"] + 1)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    fp = np.array(C.FUZZ_P)
    a.semilogy(fp[:, 0], np.maximum(fp[:, 1], 1e-3), "ko", ms=3, label=f"bits que cambian ({C.FUZZ_NV})")
    a.semilogy(fp[:, 0], np.maximum(fp[:, 2], 1e-3), "s", color=G1, mfc="white", ms=3,
               label=f"bits constantes ({C.FUZZ_NC})")
    kk = np.linspace(1, f["K"], 200)
    a.semilogy(kk, (C.FUZZ_NV - 1) * 2.0 ** -kk, "k-", lw=0.7, label="$(N_v-1)\\,2^{-K}$")
    a.semilogy(kk, C.FUZZ_NC * 2.0 ** -kk, "--", color=G1, lw=0.7, label="$N_c\\,2^{-K}$")
    a.set_xlabel("diseños K")
    a.set_ylabel("candidatos falsos por bit")
    a.set_ylim(1.5e-3, 2 * f["N"])
    a.legend(loc="upper right", fontsize=7)
    # dónde están los 128 bits de tabla en el mosaico de 16 × 54, por celda lógica
    img = np.ones((16, 54))
    filas_lc = {}
    for nombre, (fil, col) in f["hallados"].items():
        j = int(nombre[2])
        img[fil, col] = 0.35 if j % 2 == 0 else 0.65
        filas_lc.setdefault(j, []).append(fil)
    b.imshow(img, cmap="gray", vmin=0, vmax=1, aspect="auto", interpolation="nearest")
    otros = [(i // 54, i % 54) for i, c in enumerate(f["mosaicos"][0]) if c == "1"
             and [i // 54, i % 54] not in f["hallados"].values()]
    if otros:
        b.plot([c for _, c in otros], [r for r, _ in otros], "k.", ms=2.5)
    for j, fl in filas_lc.items():
        b.text(44.5, sum(fl) / len(fl), f"lc{j}", va="center", fontsize=7)
    b.set_xlim(-0.5, 53.5)
    b.set_xlabel("columna del mosaico")
    b.set_ylabel("fila")
    b.set_title("gris: tabla de cada celda; puntos: otros unos", fontsize=7)
    guardar(fig, "fuzz", comas=False)


# ---------------------------------------------------------------- arquitectura de 15a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.5, 2.9))
    a.set_xlim(0, 13)
    a.set_ylim(0.2, 6.0)
    a.axis("off")

    def linea(xs, ys, color="k", punta=True):
        a.plot(xs[:-1] + [xs[-1]], ys, color=color, lw=0.6)
        if punta:
            a.annotate("", (xs[-1], ys[-1]), (xs[-2], ys[-2]),
                       arrowprops={"arrowstyle": "->", "lw": 0.6, "color": color})
    a.text(0.0, 4.6, "dato", va="center", fontsize=7)
    a.text(0.0, 3.6, "dir", va="center", fontsize=7)
    caja(a, 0.9, 3.5, 0.9, 1.2, "mux\nval", fs=7)
    flecha(a, 0.55, 4.6, 0.9, 4.4)
    flecha(a, 0.4, 3.6, 0.9, 3.8)
    caja(a, 2.4, 2.9, 2.1, 2.4, "BRAM\n2ᴮ × W", gris="0.9", fs=7.5)
    flecha(a, 1.8, 4.1, 2.4, 4.1)
    a.text(2.1, 4.25, "ra", ha="center", fontsize=7)
    registro(a, 4.75, 3.7, 0.8)
    a.text(4.84, 4.6, "q", ha="center", fontsize=7)
    flecha(a, 4.5, 4.1, 4.75, 4.1)
    caja(a, 5.6, 3.5, 1.1, 1.2, "mux\nfwd", fs=7)
    flecha(a, 4.93, 4.1, 5.6, 4.1)
    caja(a, 7.4, 3.5, 1.6, 1.2, "+1 con\nsaturación", fs=7)
    flecha(a, 6.7, 4.1, 7.4, 4.1)
    # cuenta: la salida del mux, registrada
    linea([7.05, 7.05, 12.05, 12.05], [4.1, 5.55, 5.55, 4.5])
    registro(a, 11.96, 3.7, 0.8)
    a.text(12.05, 3.45, "cuenta", ha="center", va="top", fontsize=7)
    # escritura: nuevo a la BRAM y a nw
    linea([9.0, 9.7, 9.7, 3.45, 3.45], [4.1, 4.1, 2.5, 2.5, 2.9])
    a.text(6.4, 2.25, "wd = nuevo · wa = a1", ha="center", fontsize=7)
    linea([9.7, 9.7, 10.75, 10.75], [2.5, 2.2, 2.2, 1.8])
    # a1, aw y el comparador
    linea([2.1, 2.1, 4.75], [4.1, 1.4, 1.4])
    registro(a, 4.75, 1.0, 0.8)
    a.text(4.84, 0.75, "a1", ha="center", va="top", fontsize=7)
    caja(a, 7.4, 0.8, 1.6, 1.2, "aw = a1 ?", fs=7)
    flecha(a, 4.93, 1.4, 7.4, 1.4)
    registro(a, 10.25, 1.0, 0.8)
    registro(a, 10.65, 1.0, 0.8)
    a.text(10.5, 0.75, "aw   nw", ha="center", va="top", fontsize=7)
    flecha(a, 10.25, 1.4, 9.0, 1.4)
    flecha(a, 8.2, 2.0, 6.15, 3.5)
    a.text(7.45, 2.75, "fwd", fontsize=7)
    # nw anticipado, en gris
    linea([10.83, 11.3, 11.3, 6.15, 6.15], [1.4, 1.4, 5.1, 5.1, 4.7], color=G1)
    a.text(11.4, 2.2, "nw\nanticipado", fontsize=7, color=G1)
    a.text(0.0, 0.35, "registros en gris; la BRAM lee en un flanco y escribe un ciclo después", fontsize=7,
           style="italic")
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- diagrama de tiempos
@figura
def ondas_choque():
    """Desde la traza de la simulación (evidencia/trazas/15a-histograma-choque.json). Como ondas.dibujar, pero
    rotula también los tramos de un ciclo, y deja en blanco dato y nw cuando no valen (val y vw a cero)."""
    import json
    d = json.loads((ondas.TRAZAS / "15a-histograma-choque.json").read_text(encoding="utf-8"))["datos"]
    n = len(d["clk"]) if "clk" in d else len(d["val"])
    filas = [("clk", "reloj"), ("val", "bit"), ("dato", "bus"), ("a1", "bus"), ("q", "bus"), ("fwd", "bit"),
             ("vw", "bit"), ("nw", "bus"), ("lee", "bit"), ("val_cuenta", "bit"), ("cuenta", "bus")]
    valido = {"dato": d["val"], "nw": d["vw"], "cuenta": d["val_cuenta"]}
    fig, ax = plt.subplots(figsize=(5.2, 0.25 + 0.3 * len(filas)))
    y = 0.0
    for nombre, tipo in reversed(filas):
        if tipo == "reloj":
            for k in range(n):
                ax.plot([k, k, k + 0.5, k + 0.5, k + 1], [y, y + 0.8, y + 0.8, y, y], "k", lw=0.6)
        elif tipo == "bit":
            v = d[nombre]
            xs, ys = [], []
            for k, b in enumerate(v):
                xs += [k, k + 1]
                ys += [y + 0.8 * (b or 0)] * 2
            ax.plot(xs, ys, "k", lw=0.8)
        else:
            v = d[nombre]
            ok = valido.get(nombre, [1] * n)
            for k in range(n):
                x0, x1 = k, k + 1
                ax.fill([x0 + .1, x0 + .25, x1 - .1, x1 + .05, x1 - .1, x0 + .25],
                        [y + .4, y + .8, y + .8, y + .4, y, y], facecolor="0.92" if ok[k] else "white",
                        edgecolor="k", lw=0.5)
                if ok[k] and v[k] is not None:
                    ax.text(k + 0.5, y + 0.4, str(v[k]), ha="center", va="center", fontsize=7)
        ax.text(-0.4, y + 0.4, nombre, ha="right", va="center", fontsize=7)
        y += 1.3
    ax.set_xlim(-0.2, n + 0.2)
    ax.set_ylim(-0.3, y)
    ax.set_yticks([])
    ax.set_xticks(range(0, n + 1, 2))
    for sp in ("left", "right", "top"):
        ax.spines[sp].set_visible(False)
    ax.set_xlabel("ciclo de reloj")
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "15-ondas-choque.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- cuentas perdidas sin anticipación
@figura
def perdida():
    p = C.PERDIDA
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    s = np.array(p["sigma"])
    a.loglog(s, p["medida"], "ko", ms=3, label="modelo sin anticipación")
    a.loglog(s, p["teoria"], "-", color=G1, label="$\\sum p_i^2/(1+p_i)$")
    a.loglog(s, 1 / (2 * np.sqrt(np.pi) * s), "--", color=G2, label="$1/(2\\sqrt{\\pi}\\,\\sigma)$")
    a.set_xlabel("σ de la gaussiana (casillas)")
    a.set_ylabel("fracción de cuentas perdidas")
    a.legend(loc="upper right")
    k = np.arange(len(p["ejemplo_con"]))
    b.step(k, p["ejemplo_con"], "k", where="mid", lw=0.8, label="con anticipación (exacto)")
    b.step(k, p["ejemplo_sin"], color=G1, where="mid", lw=0.8, ls="--", label="sin anticipación")
    b.set_xlabel("casilla (respecto al centro)")
    b.set_ylabel("cuenta")
    b.set_xticks(k[::4])
    b.set_xticklabels([str(v - len(k) // 2).replace("-", "−") for v in k[::4]])
    b.set_ylim(0, max(p["ejemplo_con"]) * 1.45)
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "perdida", comas=False)


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
        print("png/15-" + nombre.replace("_", "-") + ".png")
