"""Gráficas pequeñas del capítulo 24: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap24.py (hojas de datos citadas, modelo de hdl/24a-sdram y evidencia del banco).
Salida: png/24-g-<nombre>.png.   Uso: python figuras/24_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap24 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
P, M = C.P, C.M


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def categorias(a, x, textos):
    a.set_xticks(x, textos)
    a.categorias = True


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear" and not getattr(a, "categorias", False):     # las categorías se quedan con su texto
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"24-g-{nombre}.png", dpi=300)
    plt.close(fig)


def medidas():
    m = C.medidas()
    return {k: v["palabras"] / v["ciclos"] for k, v in m.items()}


@grafica
def reparto():
    fig, (a, b) = panel()
    r = np.linspace(0.5, 15, 200)
    for vc, est, et in ((1.0, "-", "celda llena"), (0.75, "--", "medio descargada")):
        a.plot(r, 1000 * C.senal(vc, cb_cs=r), est, color="k" if vc == 1 else G1, label=et)
    a.axhline(20, color=G1, lw=0.7, ls=":", label="ΔV mín. supuesto")
    a.set_xlabel("$C_b/C_s$")
    a.set_ylabel("ΔV (mV), $V_{DD}$ = 1 V")
    a.legend(loc="upper right")
    a.set_ylim(0, 360)
    vc = np.linspace(0, 1, 200)
    b.plot(vc, 1000 * C.senal(vc), "k")
    b.axhline(0, color=G2, lw=0.6)
    b.axhspan(-20, 20, color="0.9")
    b.set_xlabel("$V_c$ / $V_{DD}$  ($C_b/C_s$ = 5)")
    b.set_ylabel("ΔV (mV)")
    b.text(0.5, 35, "zona ilegible", ha="center", fontsize=7, color=G1)
    guardar(fig, "reparto")


@grafica
def retencion():
    fig, (a, b) = panel()
    t = np.linspace(0, 1.2, 300)
    umbral = 0.5 + 0.02 * 6
    for ax, tau, et in ((a, 1.0, "τ"), (b, 0.5, "τ/2 (más calor)")):
        ax.plot(t, np.exp(-t / tau), "k")
        ax.axhline(umbral, color=G1, ls="--", lw=0.7)
        tr = C.retencion(tau)
        ax.plot([tr, tr], [0, umbral], color=G1, lw=0.7, ls=":")
        ax.plot([tr], [umbral], "ko", ms=3)
        ax.text(tr + 0.03, 0.08, f"$t_{{ret}}$ = {coma(round(tr, 2))}·τ", fontsize=7)
        ax.text(1.18, umbral + 0.03, "umbral", ha="right", va="bottom", fontsize=7, color=G1)
        ax.set_xlabel("t / τ")
        ax.set_ylim(0, 1.05)
        ax.set_title(et, fontsize=7)
    a.set_ylabel("$V_c$ / $V_{DD}$")
    guardar(fig, "retencion")


@grafica
def refresco():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    casos = [("SDR 64 Mbit", C.EM["tRFC"], C.EM["tREFI"]), ("DDR3 2 Gbit", C.DDR3["tRFC"], C.DDR3["tREFI"]),
             ("DDR4 8 Gbit", C.DDR4["tRFC"], C.DDR4["tREFI"]), ("DDR4 16 Gbit", C.DDR4["tRFC16"], C.DDR4["tREFI"])]
    x = np.arange(len(casos))
    f1 = [100 * C.frac_refresco(r, i) for _, r, i in casos]
    f2 = [100 * C.frac_refresco(r, i / 2) for _, r, i in casos]
    a.bar(x - 0.18, f1, 0.34, color=G2, edgecolor="k", lw=0.5, label="$t_{REFI}$ normal")
    a.bar(x + 0.18, f2, 0.34, color="white", edgecolor="k", lw=0.5, hatch="///", label="$t_{REFI}$/2 (> 85 °C)")
    for xi, v in zip(x, f1):
        a.text(xi - 0.18, v + 0.3, coma(round(v, 1)), ha="center", va="bottom", fontsize=7)
    categorias(a, x, [c[0] for c in casos])
    a.set_ylabel("$f_{ref}$ (%)")
    a.set_ylim(0, 16.5)
    a.legend(loc="upper left")
    guardar(fig, "refresco")


@grafica
def pico():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    casos = [("SDR 32 b\n100 MHz", C.pico(100e6, 32)), ("SDR 32 b\n166 MHz", C.pico(166e6, 32)),
             ("HyperRAM\n8 b, 200 MHz", C.pico(200e6, 8, 2)), ("DDR3L x16\n1600 MT/s", C.pico(1600e6, 16)),
             ("DDR4 x64 (K26)\n2400 MT/s", C.pico(2400e6, 64))]
    x = np.arange(len(casos))
    v = [c[1] / 1e6 for c in casos]
    a.bar(x, v, 0.55, color=G2, edgecolor="k", lw=0.5)
    a.set_yscale("log")
    for xi, vi in zip(x, v):
        a.text(xi, vi * 1.25, coma(round(vi)) if vi < 1e4 else coma(round(vi / 1e3, 1)) + " G",
               ha="center", va="bottom", fontsize=7)
    categorias(a, x, [c[0] for c in casos])
    a.set_ylabel("$B_{pico}$ (MB/s)")
    a.set_ylim(100, 1.5e5)
    guardar(fig, "pico")


@grafica
def latencia():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    tck = 10
    em = [P["CL"] * tck, (P["tRCD"] + P["CL"]) * tck, (P["tRP"] + P["tRCD"] + P["CL"]) * tck]
    d3 = [C.DDR3["CL"], C.DDR3["tRCD"] + C.DDR3["CL"], C.DDR3["tRP"] + C.DDR3["tRCD"] + C.DDR3["CL"]]
    d4 = [C.DDR4["CL"], C.DDR4["tRCD"] + C.DDR4["CL"], C.DDR4["tRP"] + C.DDR4["tRCD"] + C.DDR4["CL"]]
    x = np.arange(3)
    gb = [coma(round(C.pico(f, w) / 1e9, 1)) for f, w in ((100e6, 32), (1600e6, 16), (2400e6, 16))]
    for k, (v, g, et) in enumerate(((em, "white", f"SDR a 100 MHz ({gb[0]} GB/s)"),
                                    (d3, G2, f"DDR3L-1600 x16 ({gb[1]} GB/s)"),
                                    (d4, "0.35", f"DDR4-2400 x16 ({gb[2]} GB/s)"))):
        a.bar(x + (k - 1) * 0.26, v, 0.24, color=g, edgecolor="k", lw=0.5, label=et)
    categorias(a, x, ["acierto", "banco cerrado", "conflicto"])
    a.set_ylabel("latencia (ns)")
    a.set_ylim(0, 95)
    a.legend(loc="upper left")
    guardar(fig, "latencia")


@grafica
def rafaga():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    L = np.logspace(0, 3, 300)
    tmd3 = round((C.DDR3["tRP"] + C.DDR3["tRCD"]) / C.DDR3["tCK"])
    for tm, est, g in ((P["tRCD"], "-", G1), (P["tRP"] + P["tRCD"], "-", "k"), (tmd3, "--", "k")):
        a.plot(L, 100 * C.eta_rafaga(L, tm), est, color=g, label=f"$t_m$ = {tm}")
    a.axhline(90, color=G2, ls=":", lw=0.7)
    a.set_xscale("log")
    a.set_xlabel("L (palabras por fila)")
    a.set_ylabel("η (%)")
    a.set_ylim(0, 102)
    a.legend(loc="lower right")
    guardar(fig, "rafaga")


@grafica
def aciertos():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    h = np.linspace(0, 1, 300)
    tm = P["tRP"] + P["tRCD"]
    a.plot(h, 100 * C.eta_aciertos(h, tm), "k", label="ec. con $t_m$ = 4")
    md = medidas()
    if "seq" in md:
        a.plot([1 - 1 / M.COLUMNAS], [100 * md["seq"]], "o", mfc="white", mec="k", ms=4, label="medidas de 24a")
    if "al" in md:
        a.plot([0], [100 * md["al"]], "o", mfc="white", mec="k", ms=4)
    a.set_xlabel("tasa de aciertos de fila h")
    a.set_ylabel("η (%)")
    a.set_ylim(0, 105)
    a.legend(loc="upper left")
    guardar(fig, "aciertos")


@grafica
def aleatorio():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    B = np.arange(1, 33)
    a.plot(B, [M.ciclos_aleatorio(P, True, b) for b in B], "k.-", ms=3, label="ec., fila abierta")
    a.axhline(P["tRP"] + P["tRCD"] + 1, color=G1, ls="--", lw=0.7)
    a.text(31, P["tRP"] + P["tRCD"] + 1 - 0.12, "$t_{RP} + t_{RCD} + 1$", ha="right", va="top", fontsize=7, color=G1)
    m = C.medidas()
    if "al" in m:
        a.plot([4], [m["al"]["ciclos"] / m["al"]["palabras"]], "o", mfc="white", mec="k", ms=5,
               label="medida (B = 4)")
    a.set_xlabel("bancos B")
    a.set_ylabel("ciclos por lectura")
    a.set_ylim(4.5, 7.3)
    a.legend(loc="upper right")
    guardar(fig, "aleatorio")


@grafica
def entrelazado():
    fig, (a, b) = panel()
    B = np.arange(1, 17)
    a.plot(B, [100 * C.eta_entrelazado(x, 1, P["tRC"], P["tRRD"]) for x in B], "k.-", ms=3, label="ráfaga 1")
    a.plot(B, [100 * C.eta_entrelazado(x, 4, P["tRC"], P["tRRD"]) for x in B], ".--", color=G1, ms=3,
           label="ráfaga 4")
    a.axhline(100 / M.ciclos_aleatorio(P), color=G2, ls=":", lw=0.7)
    a.text(16, 100 / M.ciclos_aleatorio(P) + 2, "24a, en orden", ha="right", va="bottom", fontsize=7, color=G1)
    a.set_title("SDR, 100 MHz", fontsize=7)
    a.set_xlabel("bancos B")
    a.set_ylabel("$η_{max}$ (%)")
    a.set_ylim(0, 105)
    a.legend(loc="center right")
    tc = C.DDR3["tCK"]
    trc, trrd, tfaw = np.ceil(C.DDR3["tRC"] / tc), max(4, np.ceil(C.DDR3["tRRD"] / tc)), np.ceil(C.DDR3["tFAW"] / tc)
    b.plot(B, [100 * C.eta_entrelazado(x, 4, trc, trrd) for x in B], ".--", color=G1, ms=3, label="sin tFAW")
    b.plot(B, [100 * C.eta_entrelazado(x, 4, trc, trrd, tfaw) for x in B], "k.-", ms=3, label="con tFAW")
    b.set_title("DDR3L-1600 x16, BL8", fontsize=7)
    b.set_xlabel("bancos B")
    b.set_ylim(0, 105)
    b.legend(loc="lower right")
    guardar(fig, "entrelazado")


@grafica
def giro():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    k = np.arange(1, 65)
    a.plot(k, 100 * C.eta_giro(k, 1, P["CL"], 0), "k.-", ms=3, label="SDR: $t_{RW}$ = 2, $t_{WR}$ = 0, L = 1")
    a.plot(k, 100 * C.eta_giro(k, 4, 10, 20), ".--", color=G1, ms=3, label="supuesto DDR: 10 + 20, L = 4")
    a.set_xscale("log", base=2)
    a.set_xlabel("ráfagas seguidas en el mismo sentido, k")
    a.set_ylabel("$η_{giro}$ (%)")
    a.set_ylim(0, 105)
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.legend(loc="lower right")
    guardar(fig, "giro")


@grafica
def eficaz():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    m = C.medidas()
    casos = [("consecutivas\nfila abierta", "seq", C.prediccion_secuencial(4096)),
             ("al azar\nfila abierta", "al", C.prediccion_aleatoria()),
             ("consecutivas\nautoprecarga", "seq_ap", C.prediccion_secuencial(4096, abierta=False)),
             ("al azar\nautoprecarga", "al_ap", C.prediccion_aleatoria(abierta=False))]
    x = np.arange(len(casos))
    b = C.pico(100e6, 32) / 1e6
    a.bar(x, [b * c[2] for c in casos], 0.5, color=G2, edgecolor="k", lw=0.5, label="ec. (previsto)")
    for xi, (_, k, _) in zip(x, casos):
        if k in m:
            v = b * m[k]["palabras"] / m[k]["ciclos"]
            a.plot([xi], [v], "o", mfc="white", mec="k", ms=4, label="medido" if xi == 0 else None)
            a.text(xi + 0.3, v + 12, coma(round(v)), ha="left", va="bottom", fontsize=7)
    categorias(a, x, [c[0] for c in casos])
    a.set_ylabel("$B_{ef}$ (MB/s)")
    a.set_ylim(0, 470)
    a.set_xlim(-0.5, 3.9)
    a.legend(loc="upper right")
    guardar(fig, "eficaz")


@grafica
def necesario():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    usos = [("VGA 16 b", C.video(640, 480, 60, 2)), ("VGA 16 b\nl. + e.", 2 * C.video(640, 480, 60, 2)),
            ("720p 32 b", C.video(1280, 720, 60, 4)), ("720p 32 b\nl. + e.", 2 * C.video(1280, 720, 60, 4)),
            ("red 10⁶ pesos\n100 inf./s", 1e8)]
    x = np.arange(len(usos))
    a.bar(x, [u[1] / 1e6 for u in usos], 0.5, color=G2, edgecolor="k", lw=0.5)
    b = C.pico(100e6, 32)
    seq, al = b * C.prediccion_secuencial() / 1e6, b * C.prediccion_aleatoria() / 1e6
    a.axhline(seq, color="k", ls="--", lw=0.8)
    a.axhline(al, color=G1, ls=":", lw=0.8)
    a.text(4.45, seq + 10, "24a, consecutivas", ha="right", va="bottom", fontsize=7)
    a.text(4.45, al + 10, "24a, al azar", ha="right", va="bottom", fontsize=7, color=G1)
    categorias(a, x, [u[0] for u in usos])
    a.set_ylabel("caudal (MB/s)")
    a.set_ylim(0, 500)
    guardar(fig, "necesario")


@grafica
def hyper():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    n = np.logspace(np.log10(4), np.log10(4096), 300)
    for k, est, g in ((1, "--", G1), (2, "-", "k")):
        a.plot(n, 100 * C.eta_hyper(n, k), est, color=g, label=f"k = {k}")
    nm = C.hyper_n_max()
    a.axvline(nm, color=G2, ls=":", lw=0.8)
    a.text(nm * 0.9, 12, "tCSM = 4 µs", ha="right", va="bottom", fontsize=7, color=G1)
    a.set_xscale("log", base=2)
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    a.set_xlabel("bytes por transacción n")
    a.set_ylabel("$η_H$ (%)")
    a.set_ylim(0, 105)
    a.legend(loc="lower right")
    guardar(fig, "hyper")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
