"""El símbolo de una IP del libro al estilo de IP Integrator: figuras/png/NNx-ip.png.

Lo dibuja desde hdl/NNx/ip/doc/ip.json (lo escribe herramientas/ip.py) y, si existe, desde evidencia/NNx-ip.json
(lo que Vivado vio al empaquetarla): nada se teclea. Escrito aparte porque herramientas/bd_dibujo.py (agente A) aún
no existía; sigue sus reglas de estilo:
  - un rectángulo con el nombre de instancia en negrita encima y el de catálogo y versión debajo, más pequeño;
    fondo gris claro y la marca «propio» (IP del libro);
  - interfaces en el borde con el «+» de interfaz agrupada: esclavos a la izquierda, maestros a la derecha; reloj,
    reset y conduits de entrada a la izquierda, interrupciones y conduits de salida a la derecha; el trazo de una
    interfaz es grueso, el de un hilo fino; fuera, el protocolo (AXI4-Lite, AXI4-Stream) o el ancho;
  - negro y grises, 300 ppp, ancho ≤ 4,9 in, ninguna letra por debajo de 7 pt; antes de guardar se pasa
    herramientas/solapes.revisar() y, si un texto pisa algo, no se guarda.
Uso: python herramientas/ip_simbolo.py hdl/26a-fir [...]
La IP de Vitis HLS y la compuesta se dibujan con los puertos que Vivado ve en la celda; de la compuesta sale además
figuras/png/NNx-ip-dentro.png: lo de dentro, con herramientas/bd_dibujo.py (vista «datos»).
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Rectangle  # noqa: E402

from herramientas import solapes  # noqa: E402

LETRA, LETRA_PEQ = 8.0, 7.0          # pt
FILA = 0.30                          # in entre puertos
TALON = 0.28                         # in de trazo fuera de la caja
ANCHO_MAX = 4.9
ANCHO_APAISADO = 7.6
PNG = REPO / "figuras" / "png"
EVIDENCIA = Path(os.environ.get("IP_EVIDENCIA", REPO / "evidencia"))


def _ancho_texto(t, pt):
    return max(len(x) for x in t.split("\n")) * pt * 0.60 / 72   # DejaVu Sans: ≈ 0,6 em por carácter (se comprueba después con solapes)


def puertos(doc, ev):
    """(izquierda, derecha): listas de (etiqueta dentro, etiqueta fuera, es_interfaz)."""
    izq, der = [], []
    for i in doc["interfaces"]["axi"]:
        n, tipo, modo, w = i["nombre"], i["tipo"], i["modo"], i["ancho"]
        if tipo in ("AXI4-Lite", "AXI4-Stream"):
            fuera = tipo if tipo == "AXI4-Lite" else f"{tipo}\n{w} bits"
            (izq if modo == "esclavo" else der).append((n, fuera, True))
        elif tipo == "reloj":
            dom = {r["nombre"]: r["mhz"] for r in doc.get("relojes") or []}
            if n in dom:
                f = dom[n] * 10**6 if ev else None
            else:   # el del bus: la frecuencia que Vivado da a s_axi
                f = next((x.get("freq_hz") for x in (ev or {}).get("interfaces", []) if x["nombre"] == "s_axi"
                          and x.get("freq_hz")), None)
            izq.append((n, f"reloj, {round(int(f) / 1e6)} MHz" if f else "reloj", False))
        elif tipo == "reset":
            izq.append((n, "reset, bajo" if n.endswith("n") else "reset, alto", False))
        elif tipo == "interrupción":
            der.append((n, "interrupción", False))
        else:
            et = f"{n}[{w - 1}:0]" if w > 1 else n
            (izq if modo == "entrada" else der).append((et, "conduit", False))
    # orden de IP Integrator: interfaces arriba, luego reloj y reset; a la derecha, interfaces y luego hilos
    izq.sort(key=lambda p: (not p[2], p[0] not in ("aclk", "aresetn")))
    der.sort(key=lambda p: (not p[2],))
    return izq, der


def puertos_vivado(ev, doc):
    """Los puertos como los ve Vivado en la celda (evidencia/NNx-ip.json): para la IP de Vitis HLS y la compuesta,
    cuyos nombres no son los del envoltorio <n>_axi. El ancho de cada flujo, del ip.json si lo hay."""
    anchos = {}
    for i in (doc or {}).get("interfaces", {}).get("axi", []):
        if i["tipo"] == "AXI4-Stream":
            anchos[i["nombre"]] = i["ancho"]
            anchos[i["nombre"].split("_axis_", 1)[-1]] = i["ancho"]
    izq, der = [], []
    for i in ev["interfaces"]:
        n, modo = i["nombre"], i["modo"].lower()
        if "aximm" in i["vlnv"]:
            (izq if modo == "slave" else der).append((n, "AXI4-Lite" if i.get("protocolo") == "AXI4LITE" else "AXI4", True))
        elif "axis" in i["vlnv"]:
            w = anchos.get(n)
            (izq if modo == "slave" else der).append((n, "AXI4-Stream" + (f"\n{w} bits" if w else ""), True))
        else:
            (izq if modo == "slave" else der).append((n, i["vlnv"].split(":")[2], True))
    frec = next((x.get("freq_hz") for x in ev["interfaces"] if x.get("freq_hz")), None)
    relojes = [p_ for p_ in ev["pines"] if p_["tipo"] == "clk"]
    for p_ in ev["pines"]:
        n, w = p_["nombre"], p_["ancho"]
        if p_["tipo"] == "clk":
            izq.append((n, f"reloj, {round(int(frec) / 1e6)} MHz" if frec and len(relojes) == 1 else "reloj", False))
        elif p_["tipo"] == "rst":
            izq.append((n, "reset, bajo" if n.lower().endswith("n") else "reset", False))
        elif p_["tipo"] == "intr":
            der.append((f"{n}[{w - 1}:0]" if w > 1 else n, "interrupción", False))
        else:
            et = f"{n}[{w - 1}:0]" if w > 1 else n
            (izq if p_["dir"] == "I" else der).append((et, "conduit", False))
    izq.sort(key=lambda p: (not p[2],))
    der.sort(key=lambda p: (not p[2],))
    return izq, der


def dibuja(diseno: Path, png=None) -> Path:
    diseno = Path(diseno).resolve()
    docf = diseno / "ip" / "doc" / "ip.json"
    doc = json.loads(docf.read_text(encoding="utf-8")) if docf.is_file() else None
    evf = EVIDENCIA / f"{diseno.name}-ip.json"
    ev = json.loads(evf.read_text(encoding="utf-8")) if evf.is_file() else None
    if doc is None and not ev:
        raise ValueError(f"{diseno.name}: ni ip/doc/ip.json ni evidencia de Vivado")
    if ev and ev.get("validado") and (doc is None or doc.get("hls") or ev.get("compuesta")):
        izq, der = puertos_vivado(ev, doc)
        vl = ev["vlnv"].split(":")
        doc = {"nombre": vl[2].removesuffix("_axi"), "modulos": {"axi": vl[2]}, "version": vl[3],
               "marca": "Vitis HLS" if (doc or {}).get("hls") else "compuesta" if ev.get("compuesta") else "propio"}
    else:
        izq, der = puertos(doc, ev)
    n = max(len(izq), len(der))
    w_izq = max([_ancho_texto(p[0], LETRA) for p in izq] + [0.3])
    w_der = max([_ancho_texto(p[0], LETRA) for p in der] + [0.3])
    f_izq = max([_ancho_texto(p[1], LETRA_PEQ) for p in izq] + [0])
    f_der = max([_ancho_texto(p[1], LETRA_PEQ) for p in der] + [0])
    titulo = f"{doc['nombre']}_0"
    catalogo = f"{doc['modulos']['axi']}:{doc['version']}  ·  {doc.get('marca', 'propio')}"
    caja_w = max(w_izq + w_der + 0.45, _ancho_texto(catalogo, LETRA_PEQ) + 0.2, 1.6)
    caja_h = (n + 0.6) * FILA
    margen = 0.08
    ancho = f_izq + TALON + caja_w + TALON + f_der + 2 * margen + 0.1
    if ancho > ANCHO_MAX:   # antes de ir apaisado, se estrecha el hueco entre las dos columnas de puertos
        caja_w2 = max(w_izq + w_der + 0.2, _ancho_texto(catalogo, LETRA_PEQ) + 0.2, 1.6)
        ancho -= caja_w - caja_w2
        caja_w = caja_w2
    if ancho > ANCHO_APAISADO:
        raise ValueError(f"{diseno.name}: el símbolo mide {ancho:.2f} in (máximo {ANCHO_APAISADO}); agrupa puertos")
    if ancho > ANCHO_MAX:
        print(f"  {diseno.name}: {ancho:.2f} in: no cabe en la caja de texto (4,9 in); va apaisado (7,6 in)")
    alto = caja_h + 0.75
    fig = plt.figure(figsize=(ancho, alto), dpi=300)
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, ancho)
    ax.set_ylim(0, alto)
    ax.axis("off")
    x0 = margen + f_izq + TALON + 0.05
    y0 = 0.38
    ax.add_patch(Rectangle((x0, y0), caja_w, caja_h, facecolor="#ececec", edgecolor="black", linewidth=1.0))
    ax.text(x0 + caja_w / 2, y0 + caja_h + 0.09, titulo, ha="center", va="bottom", fontsize=LETRA + 1,
            fontweight="bold", family="DejaVu Sans")
    ax.text(x0 + caja_w / 2, y0 - 0.09, catalogo, ha="center", va="top", fontsize=LETRA_PEQ, family="DejaVu Sans")

    def fila(k):
        return y0 + caja_h - (k + 0.8) * FILA

    for lado, lista in (("izq", izq), ("der", der)):
        for k, (et, fuera, intf) in enumerate(lista):
            y = fila(k)
            borde = x0 if lado == "izq" else x0 + caja_w
            fin = borde - TALON if lado == "izq" else borde + TALON
            ax.plot([fin, borde], [y, y], color="black", linewidth=2.2 if intf else 0.8, solid_capstyle="butt")
            if intf:   # el «+» de interfaz agrupada, en el borde
                s = 0.055
                ax.add_patch(Rectangle((borde - s, y - s), 2 * s, 2 * s, facecolor="white", edgecolor="black",
                                       linewidth=0.7, zorder=3))
                ax.plot([borde - s * 0.6, borde + s * 0.6], [y, y], color="black", linewidth=0.7, zorder=4)
                ax.plot([borde, borde], [y - s * 0.6, y + s * 0.6], color="black", linewidth=0.7, zorder=4)
            dentro = borde + 0.1 if lado == "izq" else borde - 0.1
            ax.text(dentro, y, et, ha="left" if lado == "izq" else "right", va="center", fontsize=LETRA,
                    family="DejaVu Sans", fontweight="bold" if intf else "normal")
            ax.text(fin - 0.04 if lado == "izq" else fin + 0.04, y, fuera, ha="right" if lado == "izq" else "left",
                    va="center", fontsize=LETRA_PEQ, family="DejaVu Sans", color="#404040")
    problemas = solapes.revisar(fig)
    if problemas:
        raise ValueError(f"{diseno.name}: textos que pisan el dibujo: {problemas[:3]}")
    PNG.mkdir(parents=True, exist_ok=True)
    sal = Path(png) if png else PNG / f"{diseno.name[:3]}-ip.png"
    fig.savefig(sal, dpi=300)
    plt.close(fig)
    return sal


def dentro(diseno: Path, png=None) -> Path:
    """Lo de dentro de una IP compuesta, con herramientas/bd_dibujo.py desde evidencia/NNx-ip-dentro.json."""
    from herramientas import bd_dibujo
    diseno = Path(diseno).resolve()
    js = EVIDENCIA / f"{diseno.name}-ip-dentro.json"
    sal = Path(png) if png else PNG / f"{diseno.name[:3]}-ip-dentro.png"
    bd_dibujo.dibujar(bd_dibujo.cargar(js), sal, vista="datos")
    return sal


if __name__ == "__main__":
    for a in [x for x in sys.argv[1:] if not x.startswith("--")]:
        print(dibuja(REPO / a))
        if (EVIDENCIA / f"{Path(a).name}-ip-dentro.json").is_file():
            print(dentro(REPO / a))
