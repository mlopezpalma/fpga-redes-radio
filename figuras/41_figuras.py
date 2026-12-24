"""Figuras grandes del capítulo 41 (Kria KR260 y ROS 2): geometría, profundidad, escena, error, arquitectura,
diagrama de tiempos, diseño de bloques de la KR260 y pila de ROS 2.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Los números salen de calculos/cap41.py, del modelo de
hdl/41a-estereo-sad, de la traza del banco y de evidencia/41b-kr260.json.
Salida: png/36-<nombre>.png.   Uso: python figuras/41_figuras.py [nombre ...]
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

from calculos import cap41 as C  # noqa: E402
from ondas import dibujar  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.frameon": False, "lines.linewidth": 0.9})
PNG = Path(__file__).resolve().parent / "png"
REPO = Path(__file__).resolve().parents[1]
FIGURAS = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIGURAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    if comas:
        for a in fig.axes:
            for eje, esc in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
                if esc == "linear" and a.axison:
                    eje.set_major_formatter(plt.FuncFormatter(coma))
    fig.savefig(PNG / f"41-{nombre}.png", dpi=300, bbox_inches="tight", pad_inches=0.03)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, ls="-"):
    a.add_patch(plt.Rectangle((x, y), w, h, fc=gris, ec="k", lw=0.7, ls=ls))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dx=0, dy=0.12, ha="center"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops=dict(arrowstyle="-|>", lw=0.7, color="k", mutation_scale=7))
    if texto:
        a.text((x0 + x1) / 2 + dx, (y0 + y1) / 2 + dy, texto, ha=ha, va="bottom", fontsize=7)


@figura
def geometria():
    fig, a = plt.subplots(figsize=(5.0, 2.7))
    f, b, zp, xp = 1.0, 2.6, 5.0, 0.6
    for cx, nom in ((-b / 2, "izquierda"), (b / 2, "derecha")):
        a.plot(cx, 0, "ko", ms=4)
        a.text(cx, -0.3, nom, ha="center", va="top")
        a.plot([cx - 0.7, cx + 0.7], [f, f], "k", lw=1.2)          # plano de imagen
        a.plot([cx, xp], [0, zp], color=G1, lw=0.7)
        xi = cx + (xp - cx) * f / zp                                 # proyección en el plano
        a.plot(xi, f, "ks", ms=3)
        a.plot([cx, cx], [0, f], "k:", lw=0.6)
    a.plot(xp, zp, "k*", ms=8)
    a.text(xp + 0.12, zp, "P", fontsize=8)
    xl = -b / 2 + (xp + b / 2) * f / zp
    xr = b / 2 + (xp - b / 2) * f / zp
    a.annotate("", (xl, f + 0.25), (-b / 2, f + 0.25), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text((xl - b / 2) / 2, f + 0.33, "$x_L$", ha="center")
    a.annotate("", (xr, f + 0.25), (b / 2, f + 0.25), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text((xr + b / 2) / 2, f + 0.33, "$x_R$", ha="center")
    a.annotate("", (b / 2, 0), (-b / 2, 0), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text(0, 0.08, "base B", ha="center", va="bottom")
    a.annotate("", (-2.2, f), (-2.2, 0), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text(-2.28, f / 2, "f", ha="right", va="center")
    a.annotate("", (3.0, zp), (3.0, 0), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text(3.08, zp / 2, "Z", va="center")
    a.text(3.35, 3.0, "triángulos semejantes:\n$x_L / f = (X + B/2)/Z$\n$x_R / f = (X - B/2)/Z$\n"
           "$d = x_L - x_R = fB/Z$", fontsize=7.5)
    a.set_xlim(-2.6, 6.0)
    a.set_ylim(-0.7, 5.4)
    a.set_aspect("equal")
    a.axis("off")
    guardar(fig, "geometria", comas=False)


@figura
def profundidad():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    z = np.linspace(0.2, 30, 600)
    for bb, est in ((0.03, ":"), (0.06, "-"), (0.12, "--")):
        dz = C.error_z(z, 1, None, bb)
        a.plot(z, 100 * dz / z, "k", ls=est, label=f"B = {coma(100 * bb)} cm")
        zmax = C.focal_px() * bb                                   # d = 1: el límite
        a.plot(zmax, 100, "ko", ms=3)
    a.axhline(100, color=G2, lw=0.6)
    a.text(0.3, 104, "d = 1: δZ = Z", color=G1)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("Z (m)")
    a.set_ylabel("δZ / Z con δd = 1 (%)")
    a.legend(loc="lower right")
    zz = np.array([0.5, 1, 2, 5])
    for k, (ancho, gris) in enumerate(((160, G2), (640, G1), (1920, "k"))):
        b.bar(np.arange(4) + (k - 1) * 0.27, 100 * C.error_z(zz, 1, C.focal_px(ancho)), 0.25, color=gris,
              label=f"{ancho} píxeles")
    b.set_yscale("log")
    b.set_xticks(range(4), [f"{coma(v)} m" for v in zz])
    b.set_ylabel("δZ (cm), B = 6 cm, 70°")
    b.legend(fontsize=7)
    fig.tight_layout(w_pad=1.5)
    guardar(fig, "profundidad", comas=False)


@figura
def escena():
    izq, der, gt = C.SAD.escena(sigma=4)
    m = C.SAD.mapa(izq, der, 16, 3)
    fig, ax = plt.subplots(1, 4, figsize=(5.5, 1.35))
    for a, img, t, lim in ((ax[0], izq, "izquierda", (0, 255)), (ax[1], der, "derecha", (0, 255)),
                           (ax[2], gt, "disparidad verdadera", (0, 15)),
                           (ax[3], np.where(m < 0, 0, m), "41a (= modelo)", (0, 15))):
        a.imshow(img, cmap="gray", vmin=lim[0], vmax=lim[1], interpolation="nearest")
        a.set_title(t, fontsize=7)
        a.axis("off")
    fig.tight_layout(w_pad=0.4)
    guardar(fig, "escena", comas=False)


@figura
def error_ruido():
    fig, a = plt.subplots(figsize=(4.6, 2.2))
    sig = [0, 2, 4, 8, 12, 16, 20, 24]
    for w, est in ((3, "o-"), (5, "s--"), (7, "^:")):
        a.plot(sig, [100 * C.tasa_error(s, w) for s in sig], "k" + est, ms=3, label=f"ventana {w} × {w}")
    a.set_xlabel("σ del ruido de cada cámara (niveles de gris)")
    a.set_ylabel("píxeles erróneos (%)")
    a.set_title("error: |d − d verdadera| > 1, en los píxeles que ven las dos cámaras", fontsize=7)
    a.legend()
    a.spines[["top", "right"]].set_visible(False)
    guardar(fig, "error-ruido")


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.5, 2.5))
    fs = 7
    caja(a, 0.0, 1.75, 0.85, 0.6, "izq_e\nder_e", fs=fs)
    caja(a, 1.1, 1.45, 1.5, 1.2, "ventana\n3x3 (33a)\ncon píxel\ndoble\n{der, izq}", gris="0.92", fs=fs)
    a.text(1.85, 1.3, "memoria\nANCHO × 32 bits", ha="center", va="top", fontsize=7, color=G1)
    flecha(a, 0.85, 2.05, 1.1, 2.05)
    caja(a, 3.0, 2.2, 1.6, 0.8, "historia\nder.:\nD − 1\ncol.", gris="0.92", fs=fs)
    flecha(a, 2.6, 2.45, 3.0, 2.55)
    a.text(2.65, 1.95, "R(x)", fontsize=7)
    flecha(a, 2.6, 1.7, 4.9, 1.7)
    a.text(3.65, 1.5, "L(x)", fontsize=7)
    caja(a, 4.9, 1.4, 1.45, 1.4, "|L − R|\nen x − d\n\n3D restas", fs=fs)
    flecha(a, 4.6, 2.6, 4.9, 2.6)
    caja(a, 6.65, 1.4, 1.4, 1.4, "$c_d(x)$\n\nD sumas\nde 3 filas", fs=fs)
    flecha(a, 6.35, 2.1, 6.65, 2.1)
    caja(a, 8.35, 1.4, 1.45, 1.4, "SAD$_d$\n\nD sumas\nde 3 cols.", fs=fs)
    flecha(a, 8.05, 2.1, 8.35, 2.1)
    caja(a, 10.1, 1.4, 1.3, 1.4, "mínimo:\n\nárbol de\nlog₂ D", fs=fs)
    flecha(a, 9.8, 2.1, 10.1, 2.1)
    flecha(a, 11.4, 2.1, 11.7, 2.1)
    a.text(11.75, 2.1, "disp_s\nsad_s", va="center", fontsize=fs)
    for x, t in ((1.85, "2 ciclos"), (4.65, "etapa 1"), (7.35, "etapa 2"), (9.05, "etapa 3"),
                 (10.75, "log₂ D etapas")):
        a.text(x, 3.15, t, ha="center", fontsize=7, color=G1)
    for x in (2.8, 6.5, 8.2, 9.95, 11.55):
        a.plot([x, x], [1.15, 3.05], color=G2, lw=0.8, ls="--")
    a.text(6.3, 0.75, "val, sof y dentro (fila ≥ 2 y columna ≥ D + 1) acompañan a los datos;\n"
           "nada avanza sin val", ha="center", va="top", fontsize=7)
    a.set_xlim(-0.1, 12.7)
    a.set_ylim(0.25, 3.35)
    a.axis("off")
    guardar(fig, "arquitectura", comas=False)


@figura
def ondas():
    d = json.loads((REPO / "evidencia" / "trazas" / "41a-estereo-arranque.json").read_text())
    k = d["datos"]["sof_e"].index(1)            # primer píxel de la imagen
    dibujar("41a-estereo-arranque", PNG / "41-ondas.png",
            [("clk", "reloj"), ("val_e", "bit"), ("sof_e", "bit"), ("izq_e", "analogica"),
             ("der_e", "analogica"), ("val_s", "bit"), ("sof_s", "bit"), ("dentro_s", "bit")],
            desde=max(0, k - 2), hasta=k + 16)


@figura
def bd():
    ev = json.loads((REPO / "evidencia" / "41b-kr260.json").read_text())
    dirs = {n: (o, r) for n, o, r in ev["direcciones"]}

    def dirs_de(clave):
        return next((f"0x{int(o, 16):08X}, {int(r, 16) // 1024} KiB" for n, (o, r) in dirs.items()
                     if clave in n), "")
    bl = ev["bloques"]

    def rec(nombre):
        b = next((v for k, v in bl.items() if k == nombre), None)
        return f"{b['lut']} LUT, {b['ff']} FF" if b else ""
    fig, a = plt.subplots(figsize=(5.5, 2.9))
    fs = 7
    caja(a, 0.0, 0.4, 2.4, 2.9, "zynq_ultra_ps_e\n(ps)\n\n4 × Cortex-A53\n\nHPM0_FPD\n\n\n\nHP0_FPD",
         gris="0.9", fs=fs)
    caja(a, 2.85, 2.15, 2.25, 1.2, f"AXI\nInterconnect\n(ps_axi_periph)\n{rec('ps_axi_periph').replace(', ', ',' + chr(10))}", fs=fs)
    caja(a, 2.85, 0.4, 2.25, 0.9, f"SmartConnect\n(axi_smc)\n{rec('axi_smc').replace(', ', ',' + chr(10))}", fs=fs)
    caja(a, 5.6, 1.05, 2.4, 1.3, f"axi_dma (dma)\n{rec('dma').replace(', ', ',' + chr(10))}\n{dirs_de('dma').replace(', ', ',' + chr(10))}",
         fs=fs)
    caja(a, 9.0, 1.0, 2.5, 1.4,
         f"estereo_axis\n(sad)\n{rec('sad').replace(', ', ',' + chr(10))}\n{dirs_de('sad').replace(', ', ',' + chr(10))}", gris="0.92", fs=fs)
    flecha(a, 2.4, 2.85, 2.85, 2.85)
    flecha(a, 5.1, 2.5, 6.5, 2.35)
    a.text(5.4, 2.58, "S_AXI_LITE", fontsize=fs)
    flecha(a, 5.1, 3.05, 9.85, 2.4)
    a.text(8.2, 2.95, "s_axi", fontsize=fs)
    flecha(a, 8.0, 1.95, 9.0, 1.95)
    a.text(8.5, 2.0, "MM2S", ha="center", va="bottom", fontsize=fs)
    flecha(a, 9.0, 1.5, 8.0, 1.5)
    a.text(8.5, 1.45, "S2MM", ha="center", va="top", fontsize=fs)
    flecha(a, 6.5, 1.05, 5.1, 0.85)
    a.text(5.75, 0.8, "M_AXI_MM2S\ny M_AXI_S2MM", fontsize=fs, va="top")
    flecha(a, 2.85, 0.85, 2.4, 0.85)
    a.text(5.75, 0.15, "interrupciones mm2s y s2mm → xlconcat → pl_ps_irq0;\n"
           "pl_clk0 y proc_sys_reset a todos los bloques", ha="center", va="top", fontsize=fs, color=G1)
    a.set_xlim(-0.1, 11.6)
    a.set_ylim(-0.45, 3.4)
    a.axis("off")
    guardar(fig, "bd", comas=False)


@figura
def ros2():
    fig, a = plt.subplots(figsize=(5.5, 2.6))
    fs = 7
    caja(a, 0.0, 2.2, 3.4, 0.6, "Ubuntu 22.04 +\nROS 2 Humble\n(4 × Cortex-A53)", gris="0.9", fs=fs)
    caja(a, 0.0, 1.4, 3.4, 0.6, "xmutil y dfx-mgr, o PYNQ\n/lib/firmware/xilinx/<app>/", fs=fs)
    caja(a, 0.0, 0.6, 3.4, 0.6, "PL: AXI DMA + 41b", gris="0.92", fs=fs)
    a.text(1.7, 0.35, "Kria KR260 (K26)", ha="center", fontsize=7)
    caja(a, 3.65, 2.45, 1.45, 0.45, "cámara izq.", fs=fs)
    caja(a, 3.65, 1.8, 1.45, 0.45, "cámara der.", fs=fs)
    caja(a, 5.45, 1.95, 2.3, 0.75, "estereo_fpga\n(nodo_estereo.py)", gris="0.92", fs=fs)
    caja(a, 8.25, 1.95, 1.7, 0.75, "planificador\no mapa", fs=fs)
    flecha(a, 5.1, 2.67, 5.45, 2.5)
    flecha(a, 5.1, 2.02, 5.45, 2.15)
    flecha(a, 7.75, 2.32, 8.25, 2.32)
    a.text(8.0, 2.75, "/disparidad", ha="center", fontsize=7)
    caja(a, 5.45, 0.6, 2.3, 0.75, "agente\nmicro-ROS\n(XRCE-DDS)", fs=fs)
    caja(a, 8.25, 0.6, 1.7, 0.75, "MCU de los\nmotores", fs=fs)
    a.annotate("", (8.25, 0.97), (7.75, 0.97), arrowprops=dict(arrowstyle="<->", lw=0.7))
    a.text(8.0, 0.5, "UART o UDP", ha="center", va="top", fontsize=7)
    a.annotate("", (6.6, 1.35), (6.6, 1.95), arrowprops=dict(arrowstyle="<->", lw=0.7, ls="--"))
    a.text(6.68, 1.6, "DDS", fontsize=7)
    a.set_xlim(-0.1, 10.05)
    a.set_ylim(0.2, 3.0)
    a.axis("off")
    guardar(fig, "ros2", comas=False)


if __name__ == "__main__":
    for n in sys.argv[1:] or FIGURAS:
        try:
            FIGURAS[n]()
            print("png/36-" + n + ".png")
        except FileNotFoundError as e:
            print("falta", n, e)
