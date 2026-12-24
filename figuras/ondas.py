"""Diagramas de tiempos en blanco y negro a partir de evidencia/trazas/*.json (los escribe herramientas/traza.py).

    from ondas import dibujar
    dibujar("43a-nco-arranque", "png/43-ondas-arranque.png",
            [("clk", "reloj"), ("rst", "bit"), ("fcw", "bus"), ("seno", "analogica")], desde=0, hasta=40)

Tipos: «reloj» (se dibuja aunque no se haya muestreado), «bit», «bus» (valor en hexadecimal o decimal dentro de
cada tramo) y «analogica» (el valor como curva escalonada). Ancho 4,7 in, letra de 7 pt, 300 ppp.
"""
import json
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"
plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans"})


def dibujar(traza, salida, senales, desde=0, hasta=None, ancho_in=4.7, alto_fila=0.32, formato="x", titulo=None):
    d = json.loads((TRAZAS / f"{traza}.json").read_text(encoding="utf-8"))
    n = len(next(iter(d["datos"].values())))
    hasta = min(hasta or n, n)
    filas = len(senales) + sum(1.5 for _, t in senales if t == "analogica")
    fig, ax = plt.subplots(figsize=(ancho_in, 0.25 + alto_fila * filas))
    y = 0.0
    for nombre, tipo in reversed(senales):
        alto = 2.5 if tipo == "analogica" else 1.0
        base = y
        if tipo == "reloj":
            xs, ys = [], []
            for k in range(desde, hasta):
                xs += [k, k, k + 0.5, k + 0.5]
                ys += [0, 0.8, 0.8, 0]
            ax.plot(xs, [base + v for v in ys], "k", lw=0.6)
        else:
            v = d["datos"][nombre][desde:hasta]
            if tipo == "bit":
                xs, ys = [], []
                for k, b in enumerate(v):
                    xs += [desde + k, desde + k + 1]
                    ys += [base + 0.8 * (b or 0)] * 2
                ax.plot(xs, ys, "k", lw=0.8)
            elif tipo == "bus":
                k0 = 0
                for k in range(1, len(v) + 1):
                    if k == len(v) or v[k] != v[k0]:
                        x0, x1 = desde + k0, desde + k
                        ax.fill([x0 + .1, x0 + .3, x1 - .1, x1 + .1, x1 - .1, x0 + .3], [base + .4, base + .8, base + .8, base + .4, base, base],
                                facecolor="0.92", edgecolor="k", lw=0.6)
                        if x1 - x0 >= 2:
                            val = v[k0]
                            txt = "X" if val is None else (f"{val:x}" if formato == "x" else f"{val}")
                            ax.text((x0 + x1) / 2, base + .4, txt, ha="center", va="center", fontsize=7)
                        k0 = k
            else:   # analógica
                vv = [0 if x is None else x for x in v]
                lo, hi = min(vv), max(vv)
                esc = (alto - 0.4) / (hi - lo or 1)
                ax.step(range(desde, hasta), [base + 0.2 + (x - lo) * esc for x in vv], where="post", color="k", lw=0.7)
        ax.text(desde - 0.6, base + (0.4 if tipo != "analogica" else alto / 2), nombre, ha="right", va="center")
        y += alto + 0.5
    ax.set_xlim(desde - 0.5, hasta + 0.5)
    ax.set_ylim(-0.3, y)
    ax.set_yticks([])
    for s in ("left", "right", "top"):
        ax.spines[s].set_visible(False)
    ax.set_xlabel("ciclo de reloj")
    if titulo:
        ax.set_title(titulo)
    fig.tight_layout()
    Path(salida).parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(salida, dpi=300)
    plt.close(fig)


if __name__ == "__main__":
    print(__doc__)
    sys.exit(0)
