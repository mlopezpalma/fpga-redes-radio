"""Figuras grandes del capítulo 24: la celda DRAM, la organización de la EM638325, los estados de un banco,
la arquitectura de 24a, los diagramas de tiempos desde las trazas del banco, el caudal medido y el mapa de
la eficiencia.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/23-<nombre>.png.
Uso: python figuras/24_figuras.py [nombre ...]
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
from matplotlib.patches import FancyBboxPatch, Rectangle  # noqa: E402

from calculos import cap24 as C  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"
FIG = {}
G1, G2, G3 = "0.45", "0.78", "0.9"
P, M = C.P, C.M


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre):
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"24-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, lw=0.8):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.01,rounding_size=0.05",
                               fc=gris, ec="k", lw=lw))
    if texto:
        a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, fs=7, dx=0.0, dy=0.1, ha="center", va="bottom", doble=False):
    a.annotate("", (x1, y1), (x0, y0), arrowprops=dict(arrowstyle="<|-|>" if doble else "-|>",
                                                       lw=0.7, color="k", shrinkA=0, shrinkB=0))
    if texto:
        a.text((x0 + x1) / 2 + dx, (y0 + y1) / 2 + dy, texto, ha=ha, va=va, fontsize=fs)


def lienzo(w, h, xl, yl):
    fig, a = plt.subplots(figsize=(w, h))
    a.set_xlim(0, xl)
    a.set_ylim(0, yl)
    a.axis("off")
    fig.subplots_adjust(0, 0, 1, 1)
    return fig, a


@figura
def celda():
    """La celda 1T1C, la línea de palabra, la de bit y la fila de amplificadores (row buffer)."""
    fig, a = lienzo(5.2, 2.6, 10.4, 5.2)
    # matriz de 3 líneas de palabra × 4 líneas de bit
    xs = [2.2, 4.2, 6.2, 8.2]
    ys = [4.2, 3.3, 2.4]
    for x in xs:
        a.plot([x, x], [1.5, 4.8], "k", lw=1.0)
    for k, y in enumerate(ys):
        a.plot([1.2, 9.4], [y, y], color=G1, lw=1.0)
        a.text(1.1, y, f"palabra {k}", ha="right", va="center", fontsize=7)
    for x in xs:
        for y in ys:
            # transistor (pequeño rectángulo) y condensador (dos placas)
            a.add_patch(Rectangle((x + 0.12, y - 0.12), 0.3, 0.24, fc="white", ec="k", lw=0.6))
            a.plot([x, x + 0.12], [y, y], "k", lw=0.6)
            a.plot([x + 0.42, x + 0.6], [y, y], "k", lw=0.6)
            a.plot([x + 0.6, x + 0.6], [y - 0.16, y + 0.16], "k", lw=1.0)
            a.plot([x + 0.7, x + 0.7], [y - 0.16, y + 0.16], "k", lw=1.0)
    a.text(xs[0] + 0.65, ys[0] + 0.22, "$C_s$", ha="center", va="bottom", fontsize=7)
    for x in xs:
        a.text(x, 4.92, "bit", ha="center", va="bottom", fontsize=7)
    a.text(9.4, 1.95, "cada línea de bit: capacidad $C_b$", ha="right", va="center", fontsize=7, color=G1)
    # row buffer
    caja(a, 1.6, 0.35, 7.4, 0.8, "", G2)
    for x in xs:
        caja(a, x - 0.45, 0.45, 0.9, 0.6, "amp.", "white", fs=7)
        a.plot([x, x], [1.05, 1.5], "k", lw=1.0)
    a.text(9.2, 0.75, "row buffer", ha="left", va="center", fontsize=7.5)
    guardar(fig, "celda")


@figura
def organizacion():
    """Cuatro bancos de 2048 × 256 con su row buffer, y los campos de la dirección de 24a."""
    fig, a = lienzo(5.3, 2.7, 10.6, 5.4)
    for b in range(4):
        x = 0.4 + b * 2.55
        caja(a, x, 1.9, 2.2, 2.6, "", "white")
        for k in range(1, 8):
            a.plot([x, x + 2.2], [1.9 + k * 2.6 / 8] * 2, color=G2, lw=0.4)
        a.add_patch(Rectangle((x, 1.9 + 5 * 2.6 / 8), 2.2, 2.6 / 8, fc=G3, ec="k", lw=0.5))
        a.text(x + 1.1, 4.62, f"banco {b}", ha="center", va="bottom", fontsize=7.5)
        caja(a, x, 1.25, 2.2, 0.45, "row buffer", G2, fs=7)
    a.text(5.3, 0.98, "cada banco: 2048 filas × 256 columnas × 32 bits; en gris, la fila abierta", ha="center",
           va="center", fontsize=7)
    # dirección
    campos = [("fila (11 bits)", 11), ("banco (2)", 2), ("columna (8)", 8)]
    x = 1.6
    for t, n in campos:
        w = max(n * 0.36, 1.3)
        caja(a, x, 0.15, w, 0.55, t, "white", fs=7)
        x += w
    a.text(1.5, 0.42, "dirección de palabra", ha="right", va="center", fontsize=7)
    a.text(x + 0.1, 0.42, "bit 0", ha="left", va="center", fontsize=7)
    guardar(fig, "organizacion")


@figura
def banco_estados():
    """Estados de un banco y las órdenes, con el tiempo mínimo de cada arco."""
    fig, a = lienzo(5.3, 2.7, 10.6, 5.4)
    caja(a, 0.4, 2.2, 2.0, 1.0, "en reposo\n(precargado)", G3)
    caja(a, 4.3, 2.2, 2.0, 1.0, "fila abierta\n(activo)", G2)
    caja(a, 8.2, 3.9, 2.0, 1.0, "leyendo", "white")
    caja(a, 8.2, 0.5, 2.0, 1.0, "escribiendo", "white")
    caja(a, 0.4, 4.2, 2.0, 0.9, "refrescando", "white")
    flecha(a, 2.4, 2.95, 4.3, 2.95, "ACT", dy=0.08)
    flecha(a, 4.3, 2.45, 2.4, 2.45, "PRE", dy=-0.08, va="top")
    a.text(5.3, 3.3, "tRCD antes de leer", ha="center", va="bottom", fontsize=7, color=G1)
    a.text(3.35, 1.95, "tRAS desde ACT; tRP\nhasta el ACT siguiente", ha="center", va="top", fontsize=7, color=G1)
    flecha(a, 6.3, 3.0, 8.2, 4.3, "READ", dx=-0.2, dy=0.1, ha="right")
    flecha(a, 8.2, 3.95, 6.3, 2.85)
    a.text(7.6, 3.1, "dato a CL", ha="left", va="center", fontsize=7, color=G1)
    flecha(a, 6.3, 2.4, 8.2, 1.1, "WRITE", dx=-0.2, dy=-0.1, ha="right", va="top")
    flecha(a, 8.2, 1.45, 6.3, 2.55)
    a.text(7.6, 2.05, "tWR antes de PRE", ha="left", va="center", fontsize=7, color=G1)
    flecha(a, 1.0, 3.2, 1.0, 4.2, "REF", dx=-0.15, dy=0.0, ha="right", va="center")
    flecha(a, 1.8, 4.2, 1.8, 3.2, "tRFC", dx=0.15, dy=0.0, ha="left", va="center")
    a.text(2.7, 4.65, "REF solo con todos los\nbancos en reposo", ha="left", va="center", fontsize=7)
    a.text(0.4, 0.95, "ACT a ACT del mismo banco: tRC\nACT a ACT de otro banco: tRRD", ha="left", va="center",
           fontsize=7)
    guardar(fig, "banco-estados")


@figura
def arquitectura():
    """Bloques de 24a: petición retenida, tabla de filas, contadores, FSM, registros y tubería de lectura."""
    fig, a = lienzo(5.4, 3.0, 10.8, 6.0)
    caja(a, 0.2, 4.2, 2.0, 1.3, "petición\nretenida\nr_val, r_dir,\nr_dato, r_mas", "white", fs=7)
    caja(a, 3.0, 4.5, 2.4, 1.1, "tabla de filas\nabierto[b], fila_ab[b]\n(4 × 12 bits)", G3, fs=7)
    caja(a, 3.0, 2.9, 2.4, 1.2, "contadores\nc_rcd, c_pre, c_act [b]\nc_glob, c_bus", G3, fs=7)
    caja(a, 3.0, 1.4, 2.4, 1.1, "refresco\ncuenta_ref → ref_pend", G3, fs=7)
    caja(a, 6.2, 2.3, 2.0, 2.6, "máquina\nde estados\n\nespera, PRE,\nREF, REF, MRS,\nmarcha", G2, fs=7)
    caja(a, 9.0, 2.6, 1.6, 2.0, "registros\nde patillas\nCS#, RAS#,\nCAS#, WE#,\nBA, A, DQM,\nDQ", "white", fs=7)
    caja(a, 6.2, 0.3, 2.0, 1.1, "tubería de\nlectura (CL + 1)", "white", fs=7)
    caja(a, 9.0, 0.3, 1.6, 1.1, "lec_dato\nlec_val", "white", fs=7)
    flecha(a, 2.2, 4.85, 3.0, 4.85)
    flecha(a, 5.4, 5.05, 6.2, 4.6, "acierto", dx=0.1, dy=0.08, ha="left")
    flecha(a, 5.4, 3.5, 6.2, 3.5, "= 0", dy=0.06)
    flecha(a, 5.4, 1.95, 6.2, 2.6)
    flecha(a, 8.2, 3.6, 9.0, 3.6)
    flecha(a, 7.2, 2.3, 7.2, 1.4)
    flecha(a, 8.2, 0.85, 9.0, 0.85)
    flecha(a, 9.8, 2.6, 9.8, 1.4, "sd_dq_i", dx=0.12, dy=0.0, ha="left", va="center")
    a.text(1.2, 3.9, "pet_val / pet_listo", ha="center", va="top", fontsize=7)
    flecha(a, 1.2, 3.4, 1.2, 4.2)
    a.text(9.8, 4.75, "a la SDRAM", ha="center", va="bottom", fontsize=7)
    guardar(fig, "arquitectura")


# ---------------------------------------------------------------- diagramas de tiempos desde la traza
ORDEN = {(1, 1, 1): "", (0, 1, 1): "ACT", (1, 0, 1): "RD", (1, 0, 0): "WR", (0, 1, 0): "PRE",
         (0, 0, 1): "REF", (0, 0, 0): "MRS"}


def _tiempos(traza, nombre, desde, hasta, filas):
    d = json.loads((TRAZAS / f"{traza}.json").read_text(encoding="utf-8"))["datos"]
    hasta = min(hasta, len(d["rst"]))
    n = hasta - desde
    orden = [ORDEN.get((d["sd_ras_n"][k], d["sd_cas_n"][k], d["sd_we_n"][k]), "?") for k in range(desde, hasta)]
    series = {"orden": orden}
    for s in ("sd_ba", "sd_a", "pet_val", "pet_listo", "pet_dir", "lec_val"):
        series[s] = d[s][desde:hasta]
    series["lec_dato"] = [f"{v & 0xFF:02x}" if lv else None
                          for v, lv in zip(d["lec_dato"][desde:hasta], d["lec_val"][desde:hasta])]
    alto = 0.28 * (len(filas) + 1)
    fig, a = plt.subplots(figsize=(5.4, alto + 0.35))
    y = 0
    for etiqueta, clave, tipo in reversed(filas):
        if tipo == "reloj":
            xs, ys = [], []
            for k in range(n):
                xs += [k, k, k + 0.5, k + 0.5]
                ys += [0, 0.7, 0.7, 0]
            a.plot(xs, [y + v for v in ys], "k", lw=0.5)
        elif tipo == "bit":
            v = series[clave]
            xs, ys = [], []
            for k, b in enumerate(v):
                xs += [k, k + 1]
                ys += [y + 0.7 * (b or 0)] * 2
            a.plot(xs, ys, "k", lw=0.8)
        else:
            v = series[clave]
            k0 = 0
            for k in range(1, n + 1):
                if k == n or v[k] != v[k0]:
                    x0, x1 = k0, k
                    if v[k0] in ("", None):          # sin orden o sin dato: una raya a media altura
                        m = .15 if clave == "orden" else .05
                        a.plot([x0 + m, x1 - m], [y + .35, y + .35], color=G1, lw=0.6)
                    elif clave == "orden" and x1 - x0 == 1 and n > 16:
                        # orden de un ciclo en una traza larga: el nombre no cabe en el ciclo; marca gris
                        # del ancho del ciclo abajo y el nombre encima, sin caja
                        caja(a, x0 + .04, y + .02, .92, .22, "", G3, lw=0.5)
                        a.text(x0 + .5, y + .5, v[k0], ha="center", va="center", fontsize=7)
                    else:                            # caja redondeada con el valor dentro
                        val = v[k0]
                        txt = val if isinstance(val, str) else (f"{val:x}" if tipo == "hex" else str(val))
                        fs = 7
                        caja(a, x0 + .04, y + .02, x1 - x0 - .08, .66, txt, G3 if tipo == "bus" else "white",
                             fs=fs, lw=0.5)
                    k0 = k
        a.text(-0.4, y + 0.35, etiqueta, ha="right", va="center", fontsize=7)
        y += 1.0
    a.set_xlim(-0.2, n + 0.3)
    a.set_ylim(-0.4, y)
    a.set_yticks([])
    a.set_xticks(range(0, n + 1, 2), [str(desde + k) for k in range(0, n + 1, 2)])
    for s in ("left", "right", "top"):
        a.spines[s].set_visible(False)
    a.set_xlabel("ciclo de reloj (de la traza)", fontsize=7)
    a.tick_params(labelsize=7)
    fig.subplots_adjust(left=0.17, right=0.99, top=0.98, bottom=0.12 if len(filas) > 6 else 0.16)
    guardar(fig, nombre)


FILAS = [("clk", None, "reloj"), ("orden", "orden", "bus"), ("sd_ba", "sd_ba", "dec"), ("sd_a", "sd_a", "hex"),
         ("pet_val", "pet_val", "bit"), ("pet_listo", "pet_listo", "bit"),
         ("lec_val", "lec_val", "bit"), ("lec_dato[7:0]", "lec_dato", "bus")]


@figura
def ondas_inicio():
    _tiempos("24a-sdram-inicio", "ondas-inicio", 4, 26,
             [f for f in FILAS if f[1] in (None, "orden", "sd_a", "pet_listo")])


@figura
def ondas_filas():
    _tiempos("24a-sdram-filas", "ondas-filas", 0, 23, FILAS)


@figura
def caudal():
    """Ciclos por palabra y MB/s medidos frente a la previsión, y las órdenes de la prueba al azar."""
    m = C.medidas()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1.5, 1]})
    casos = [("consec.\nabierta", "seq", 1 / C.prediccion_secuencial(4096)),
             ("al azar\nabierta", "al", 1 / C.prediccion_aleatoria()),
             ("consec.\nautoprec.", "seq_ap", 1 / C.prediccion_secuencial(4096, abierta=False)),
             ("al azar\nautoprec.", "al_ap", 1 / C.prediccion_aleatoria(abierta=False))]
    x = np.arange(len(casos))
    a.bar(x, [c[2] for c in casos], 0.5, color=G2, edgecolor="k", lw=0.5, label="previsto (ecs.)")
    for xi, (_, k, _) in zip(x, casos):
        if k in m:
            t = m[k]["ciclos"] / m[k]["palabras"]
            a.plot([xi], [t], "o", mfc="white", mec="k", ms=4, label="medido" if xi == 0 else None)
            mb = C.pico(100e6, 32) / 1e6 * m[k]["palabras"] / m[k]["ciclos"]
            a.text(xi, t + 0.35, f"{coma(round(t, 2))}\n{coma(round(mb))} MB/s", ha="center", va="bottom",
                   fontsize=7)
    a.set_xticks(x, [c[0] for c in casos])
    a.set_ylabel("ciclos por palabra")
    a.set_ylim(0, 10.5)
    a.legend(loc="upper left")
    a.spines[["top", "right"]].set_visible(False)
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    if "al" in m:
        o = m["al"]["ordenes"]
        ks = ["ACT", "PRE", "READ", "WRITE", "REF"]
        b.barh(range(len(ks)), [o[k] for k in ks], color=G2, edgecolor="k", lw=0.5)
        b.set_yticks(range(len(ks)), ks)
        b.invert_yaxis()
        for i, k in enumerate(ks):
            b.text(o[k] + 80, i, str(o[k]), va="center", ha="left", fontsize=7)
        b.set_xlim(0, 6800)
        b.set_xlabel("órdenes (prueba al azar)")
        b.spines[["top", "right"]].set_visible(False)
        b.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    fig.tight_layout(pad=0.3, w_pad=1.2)
    guardar(fig, "caudal")


@figura
def eficiencia():
    """η(h, L) = L / (L + (1 − h)·t_m): ráfagas de L palabras con una tasa de aciertos h."""
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    h = np.linspace(0, 1, 300)
    tm = P["tRP"] + P["tRCD"]
    for L, est, g in ((1, "-", "k"), (4, "--", "k"), (16, "-", G1), (64, "--", G1)):
        a.plot(h, 100 * L / (L + (1 - h) * tm), est, color=g, label=f"L = {L}")
    m = C.medidas()
    for k, hh in (("seq", 1 - 1 / M.COLUMNAS), ("al", 0.0)):
        if k in m:
            a.plot([hh], [100 * m[k]["palabras"] / m[k]["ciclos"]], "o", mfc="white", mec="k", ms=4,
                   label="24a medido" if k == "seq" else None)
    a.annotate("acceso al azar\n(L = 1, h = 0)", (0.0, 100 / (1 + tm)), (0.12, 8), fontsize=7,
               arrowprops=dict(arrowstyle="-", lw=0.5, color=G1))
    a.set_xlabel("tasa de aciertos de fila h")
    a.set_ylabel("η (%)")
    a.set_ylim(0, 105)
    a.set_xlim(-0.02, 1.02)
    a.legend(loc="lower right", ncol=2)
    a.spines[["top", "right"]].set_visible(False)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3)
    guardar(fig, "eficiencia")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
