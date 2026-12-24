"""Dibuja un diseño de bloques de Vivado desde el JSON de herramientas/bd_exporta.tcl, al estilo de IP Integrator.

Lo que sale es lo que hay en Vivado: celdas, interfaces, pines, redes, puertos y direcciones se leen del JSON; aquí
solo se decide la disposición, y también sale del diseño:
  - columnas por profundidad desde el procesador (o desde las celdas de «raices», si el JSON las da): primero por
    las interfaces y los hilos de datos e interrupción, del maestro o la salida a la entrada; las celdas que solo
    cuelgan de un reloj o un reset, después, por esas redes;
  - en cada columna, las celdas por el baricentro de quien las gobierna; las de reloj y reset, abajo;
  - conexiones ortogonales: cada red tiene su carril vertical en el hueco entre columnas y, si salta columnas o
    vuelve hacia atrás, su calle horizontal bajo el dibujo. Ningún texto queda en un hueco ni en una calle.
Estilo (blanco y negro, letra ≥ 7 pt): nombre de instancia en negrita encima de la caja, catálogo y versión debajo
(y los recursos si se dan); interfaces con «+» en el borde (esclavos a la izquierda, maestros a la derecha);
interfaces en trazo grueso, hilos finos, relojes discontinuos y resets de trazo y punto; el PS sombreado y el IP
propio (module_ref o un fabricante que no es xilinx.com) con fondo gris claro y la marca «propio»; los puertos
externos con la forma de puerto de Vivado en el borde.

Vistas: «todo»; «datos» (sin relojes ni resets: las celdas que solo tienen eso desaparecen); «relojes» (solo
relojes, resets y lo que une las celdas de reloj y reset). La disposición se calcula siempre con el diseño entero,
así las vistas de un mismo diseño se superponen.
Diferencia: con «previo» (el JSON del paso anterior) lo que ya estaba va en gris y lo que añade el paso, en negro.
Tramos: ninguna red comparte un tramo de línea con otra; los carriles de cada hueco se ordenan para evitarlo y
tramos_compartidos() lo comprueba al trazar (lo cuenta herramientas/solapes.py, tipo «tramo»).
Partir: dibujar_partido() reparte en varias figuras un diseño que no cabe (la generación de relojes y resets con el
procesador, y su reparto a los demás bloques).
Mapa de direcciones: con tabla=True se dibuja debajo; tabla_markdown() da la misma tabla en Markdown.

Uso:  python herramientas/bd_dibujo.py diseño.json salida.png [--previo anterior.json] [--vista datos|relojes]
                                      [--recursos evidencia.json] [--tabla] [--titulo "…"] [--ancho 5.5]
                                      [--partir]   (varias figuras si no cabe: dibujar_partido)
      python herramientas/bd_dibujo.py diseño.json --markdown
En una figura:  from herramientas import bd_dibujo; bd_dibujo.dibujar(bd, png, previo=..., vista=...)
"""
from __future__ import annotations

import json
import sys
from collections import defaultdict
from pathlib import Path

import matplotlib
if __name__ == "__main__":
    matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.font_manager import FontProperties  # noqa: E402
from matplotlib.patches import Polygon, Rectangle  # noqa: E402
from matplotlib.textpath import TextPath  # noqa: E402

FAM = "DejaVu Sans"
FP_PIN = FontProperties(family=FAM, stretch="condensed", size=7)
FP_NOM = FontProperties(family=FAM, stretch="condensed", weight="bold", size=8)
FP_VLNV = FontProperties(family=FAM, stretch="condensed", size=7)
# medidas en pulgadas
PASO_PIN = 0.15        # entre dos puertos del mismo borde
MARGEN_CAJA = 0.06     # arriba y abajo de los puertos dentro de la caja
ALTO_NOM, ALTO_LIN = 0.15, 0.125
SEP_CELDAS = 0.14      # entre el texto de una celda y el nombre de la siguiente
PASO_CARRIL = 0.06     # entre carriles verticales de un hueco y entre calles
HUECO_MIN = 0.22
CUADRO = 0.075         # el «+» de las interfaces
GRIS_VIEJO, GRIS_RELOJ = "0.62", "0.0"
LW = {"intf": 1.7, "dato": 0.7, "intr": 0.7, "clk": 0.7, "rst": 0.7}
LS = {"intf": "-", "dato": "-", "intr": "-", "clk": (0, (3.5, 2.0)), "rst": (0, (5.0, 1.6, 1.0, 1.6))}
ORDEN_TIPO = {"intf": 0, "dato": 1, "intr": 2, "clk": 3, "rst": 4}


def ancho_texto(s: str, fp=FP_PIN) -> float:
    if not s:
        return 0.0
    return TextPath((0, 0), s, prop=fp).get_extents().width / 72 * 1.04 + 0.01


def cargar(ruta) -> dict:
    return json.loads(Path(ruta).read_text(encoding="utf-8"))


# ------------------------------------------------------------------ el modelo: terminales y aristas
def _es_proc(c):
    return any(k in c["vlnv"].lower() for k in ("zynq_ultra_ps_e", "processing_system7", "hps", "niosv",
                                                 "vexriscv", "microblaze"))


def _propio(c):
    if c.get("fabricante"):
        return False
    return c.get("tipo") == "module_ref" or ":module_ref:" in c["vlnv"] or not c["vlnv"].startswith("xilinx.com")


def _tipo_pin(p):
    t = (p.get("tipo") or "").lower()
    return {"clk": "clk", "rst": "rst", "intr": "intr"}.get(t, "dato")


FRECUENCIAS = True     # la frecuencia de cada salida de reloj en su etiqueta (dibujar(..., frecuencias=False))


def modelo(bd: dict) -> dict:
    """Terminales (celda, nombre) con lado, tipo y etiqueta; aristas (conductor, receptor, tipo, red)."""
    term, aristas = {}, []
    celdas = {c["nombre"]: c for c in bd["celdas"]}
    for c in bd["celdas"]:
        for i in c["interfaces"]:
            modo = i["modo"].lower()
            lado = "der" if modo in ("master", "mirroredslave") else "izq"
            term[(c["nombre"], i["nombre"])] = {"lado": lado, "tipo": "intf", "etq": i["nombre"]}
        for p in c["pines"]:
            lado = "der" if p["dir"] in ("O", "IO") else "izq"
            etq = p["nombre"]
            if FRECUENCIAS and _tipo_pin(p) == "clk" and p["dir"] == "O" and p.get("freq_hz"):
                f = float(p["freq_hz"]) / 1e6
                etq += f" · {f:.6g} MHz".replace(".", ",")
            term[(c["nombre"], p["nombre"])] = {"lado": lado, "tipo": _tipo_pin(p), "etq": etq,
                                                 "dir": p["dir"]}
    puertos = {}
    for p in bd.get("puertos", []):
        puertos[p["nombre"]] = {"tipo": _tipo_pin(p), "dir": p["dir"], "intf": False}
    for p in bd.get("puertos_intf", []):
        puertos[p["nombre"]] = {"tipo": "intf", "dir": None, "modo": p["modo"], "intf": True}

    def extremo(e):
        if "/" in e:
            c, n = e.split("/", 1)
            return (c, n)
        return ("<puerto>", e)

    for es_intf, redes in ((True, bd.get("redes_intf", [])), (False, bd.get("redes", []))):
        for r in redes:
            ex = [extremo(e) for e in r["extremos"]]
            cond, rec = None, []
            for e in ex:
                if e[0] == "<puerto>":
                    p = puertos.get(e[1], {})
                    # un puerto de entrada gobierna la red; uno de salida la recibe. En las interfaces, el puerto
                    # gobierna si la celda unida es esclava
                    otro = next((x for x in ex if x[0] != "<puerto>"), None)
                    if es_intf:
                        gob = otro is not None and term.get(otro, {}).get("lado") == "izq"
                    else:
                        gob = p.get("dir") == "I"
                    if gob and cond is None:
                        cond = e
                    else:
                        rec.append(e)
                    continue
                t = term.get(e)
                if t is None:
                    continue
                if t["lado"] == "der" and cond is None:
                    cond = e
                else:
                    rec.append(e)
            if cond is None or not rec:
                continue
            tipo = "intf" if es_intf else term.get(cond, {}).get("tipo") if cond[0] != "<puerto>" else \
                puertos.get(cond[1], {}).get("tipo", "dato")
            if not es_intf:
                tipos = {term[x]["tipo"] for x in [cond] + rec if x in term}
                tipo = next((t for t in ("clk", "rst", "intr") if t in tipos), "dato")
            for x in rec:
                aristas.append({"de": cond, "a": x, "tipo": tipo, "red": r["nombre"]})
    return {"term": term, "aristas": aristas, "celdas": celdas, "puertos": puertos}


def _infra(m):
    """Celdas de reloj y reset: tienen alguna salida de reloj o reset y ninguna interfaz conectada."""
    out = set()
    con_intf = {a["de"][0] for a in m["aristas"] if a["tipo"] == "intf"} | \
               {a["a"][0] for a in m["aristas"] if a["tipo"] == "intf"}
    for (c, _), t in m["term"].items():
        if t["lado"] == "der" and t["tipo"] in ("clk", "rst") and c not in con_intf:
            out.add(c)
    return out


def columnas(bd, m) -> dict:
    """Capas por el camino más largo desde las raíces, sin las aristas que vuelven hacia atrás (ciclos)."""
    celdas = list(m["celdas"])
    raices = bd.get("raices") or [c for c in celdas if _es_proc(m["celdas"][c])] or celdas[:1]
    col = {r: 0 for r in raices}
    for fase in (("intf", "dato", "intr"), ("clk", "rst", "intf", "dato", "intr")):
        suc = defaultdict(list)
        for a in m["aristas"]:
            if a["tipo"] in fase and a["de"][0] != "<puerto>" and a["a"][0] != "<puerto>" \
                    and a["a"][0] != a["de"][0]:
                suc[a["de"][0]].append(a["a"][0])
        # búsqueda en profundidad: las aristas hacia una celda de la pila actual cierran un ciclo y no cuentan
        adelante, estado = defaultdict(list), {}

        def dfs(u):
            estado[u] = 1
            for v in suc[u]:
                if v in raices or (v in col and v not in alcanzadas):
                    continue
                if estado.get(v) == 1:
                    continue
                adelante[u].append(v)
                if v not in estado:
                    dfs(v)
            estado[u] = 2
        alcanzadas = set()
        pendientes = [c for c in col]
        for r in pendientes:
            alcanzadas.add(r)
        for r in pendientes:
            if r not in estado:
                dfs(r)
        orden, vis = [], set()

        def topo(u):
            vis.add(u)
            for v in adelante[u]:
                if v not in vis:
                    topo(v)
            orden.append(u)
        for r in pendientes:
            if r not in vis:
                topo(r)
        for u in reversed(orden):
            for v in adelante[u]:
                if v in pendientes:
                    continue
                col[v] = max(col.get(v, 0), col[u] + 1)
    for c in celdas:            # lo que no cuelga de nadie: junto al procesador
        col.setdefault(c, 1)
    return col


# ------------------------------------------------------------------ geometría
class Caja:
    def __init__(self, nombre, cel, izq, der, recursos):
        self.nombre, self.cel = nombre, cel
        self.izq, self.der = izq, der            # listas de nombres de terminal
        v = cel["vlnv"].split(":")
        self.vlnv = f"{v[2]}:{v[3]}" if len(v) == 4 else cel["vlnv"]
        if _propio(cel):
            self.vlnv += " · propio"
        self.rec = recursos
        self.n = max(len(izq), len(der), 1)
        self.h = self.n * PASO_PIN + 2 * MARGEN_CAJA


def _texto_recursos(b):
    """Partes «N LUT», «N FF»… de report_utilization -hierarchical (ceros fuera)."""
    if not b:
        return []
    partes = []
    for k, nom in (("lut", "LUT"), ("ff", "FF"), ("bram", "BRAM"), ("dsp", "DSP")):
        v = b.get(k)
        if v:
            v = int(v) if float(v).is_integer() else v
            partes.append((f"{v:,}" if isinstance(v, int) else f"{v:g}").replace(",", "\u202f").replace(".", ",")
                          + f" {nom}")
    return partes or ["0 LUT · 0 FF"]


def _lineas(partes, ancho):
    """Reparte las partes en líneas que no pasan de «ancho» (al menos una parte por línea)."""
    lin = []
    for p in partes:
        if lin and ancho_texto(lin[-1] + " · " + p, FP_VLNV) <= ancho:
            lin[-1] += " · " + p
        else:
            lin.append(p)
    return lin


def dibujar(bd: dict, png=None, previo: dict | None = None, vista: str = "todo", recursos: dict | None = None,
            tabla: bool = False, titulo: str | None = None, ancho_max: float = 5.5, leyenda: bool = True,
            celdas: list | None = None, foco: bool = False, exteriores: str = "entradas",
            exteriores_de: list | None = None, puertos: bool = True):
    """celdas: solo esas celdas (y sus puertos externos). foco (con previo): lo nuevo del paso y sus vecinos.
    exteriores (con celdas): «entradas» dibuja como puerto «celda/pin» lo que gobierna a una celda visible desde
    fuera de la figura; «todos», también lo que una celda visible gobierna fuera; «ninguno», nada. exteriores_de:
    solo para esas celdas visibles. puertos=False: sin los puertos externos del diseño (otra figura los enseña)."""
    m = modelo(bd)
    col = columnas(bd, m)
    infra = _infra(m)
    mp = modelo(previo) if previo else None
    viejas = set() if mp is None else {(a["de"], a["a"]) for a in mp["aristas"]}
    celdas_viejas = set() if mp is None else set(mp["celdas"])
    term_viejos = set() if mp is None else set(mp["term"])
    recursos = recursos or {}

    def visible(a):
        if vista == "datos":
            return a["tipo"] not in ("clk", "rst") and not (a["de"][0] in infra and a["a"][0] in infra)
        if vista == "relojes":
            return a["tipo"] in ("clk", "rst") or (a["de"][0] in infra and a["a"][0] in infra)
        return True
    ars = [a for a in m["aristas"] if visible(a)]
    if foco and mp is not None:
        nuevas = [a for a in ars if (a["de"], a["a"]) not in viejas]
        celdas = {x[0] for a in nuevas for x in (a["de"], a["a"]) if x[0] != "<puerto>"}
        celdas |= set(m["celdas"]) - celdas_viejas
        ars = [a for a in ars if (a["de"], a["a"]) not in viejas or "<puerto>" not in (a["de"][0], a["a"][0])]
    if celdas is not None:
        celdas = set(celdas)
        dentro = [a for a in ars if all(x[0] in celdas or x[0] == "<puerto>" for x in (a["de"], a["a"]))]
        if not foco:
            # lo que une una celda visible con otra que no está en esta figura no se pierde: el otro extremo se
            # dibuja como un puerto con su nombre, «celda/pin», en el borde
            for a in ars:
                de_fuera = a["de"][0] not in celdas and a["de"][0] != "<puerto>"
                a_fuera = a["a"][0] not in celdas and a["a"][0] != "<puerto>"
                if de_fuera == a_fuera or exteriores == "ninguno" or (a_fuera and exteriores != "todos"):
                    continue
                if "<puerto>" in (a["de"][0], a["a"][0]):    # celda de fuera con un puerto externo: no se ve
                    continue
                if exteriores_de is not None and (a["a"] if de_fuera else a["de"])[0] not in exteriores_de:
                    continue
                lejos = a["de"] if de_fuera else a["a"]
                nombre = f"{lejos[0]}/{lejos[1]}"
                m["puertos"][nombre] = {"tipo": a["tipo"], "dir": "I" if de_fuera else "O", "intf": a["tipo"] == "intf",
                                        "remoto": True}
                b = dict(a)
                b["de" if de_fuera else "a"] = ("<puerto>", nombre)
                dentro.append(b)
        ars = dentro
    if not puertos:
        ars = [a for a in ars if not (m["puertos"].get(a["de"][1] if a["de"][0] == "<puerto>" else a["a"][1], {})
                                      .get("remoto") is None and "<puerto>" in (a["de"][0], a["a"][0]))]
    usados = {a["de"] for a in ars} | {a["a"] for a in ars}
    cel_vis = [c for c in m["celdas"] if any(t[0] == c for t in usados)]
    if vista == "relojes" and celdas is None:
        cel_vis = [c for c in m["celdas"]]
    if vista == "relojes":
        # el árbol de reloj y reset se lee mejor con las fuentes a la izquierda y todos los que las reciben en
        # una columna a la derecha: el procesador, las celdas de reloj y reset por su profundidad, y el resto juntas
        col = dict(col)
        fuentes = [c for c in cel_vis if c in infra or _es_proc(m["celdas"][c])]
        ultima = max([col[c] for c in fuentes] + [0]) + 1
        for c in cel_vis:
            if c not in fuentes:
                col[c] = ultima
    # columnas sin huecos: solo las que tienen alguna celda visible, en su orden
    usadas = sorted({col[c] for c in cel_vis})
    col = {c: usadas.index(k) if k in usadas else 0 for c, k in col.items()}
    ncol = len(usadas) or 1

    # puertos externos: los que gobiernan, a la izquierda; los que reciben, a la derecha
    p_izq = sorted({a["de"][1] for a in ars if a["de"][0] == "<puerto>"})
    p_der = sorted({a["a"][1] for a in ars if a["a"][0] == "<puerto>"})

    # orden de filas por baricentro, columna a columna
    pos_celda, filas = {}, defaultdict(list)
    for c in cel_vis:
        filas[col[c]].append(c)
    for k in range(ncol):
        def bari(c):
            ys = [pos_celda[a["de"][0]] for a in m["aristas"] if a["a"][0] == c and a["de"][0] in pos_celda
                  and a["tipo"] not in ("clk", "rst")]
            raices = bd.get("raices") or []
            orden_raiz = raices.index(c) if c in raices else len(raices)
            return (c in infra, sum(ys) / len(ys) if ys else 1e3 + orden_raiz, c)
        filas[k].sort(key=bari)
        for i, c in enumerate(filas[k]):
            pos_celda[c] = i + 0.5 * k / max(ncol, 1)

    cajas = {}
    for c in cel_vis:
        ts = sorted({t[1] for t in usados if t[0] == c})
        if vista == "relojes":
            ts = sorted({t[1] for t in usados if t[0] == c}) or []
        izq = [t for t in ts if m["term"][(c, t)]["lado"] == "izq"]
        der = [t for t in ts if m["term"][(c, t)]["lado"] == "der"]
        cajas[c] = Caja(c, m["celdas"][c], izq, der, _texto_recursos(recursos.get(c)))
        b = cajas[c]
        # ancho: las etiquetas de los dos bordes que caen en la misma fila no deben tocarse. Se prueba a bajar los
        # puertos de la derecha s filas (escalonado) y se queda el más estrecho; a igual ancho, el más bajo
        wl = [ancho_texto(m["term"][(c, t)]["etq"]) + 0.075 for t in izq]
        wr = [ancho_texto(m["term"][(c, t)]["etq"]) + 0.075 for t in der]
        mejor = None
        for s in range(0, len(izq) + 1):
            w = max(wl + wr + [0.3]) + 0.12
            for i, a_ in enumerate(wl):
                if 0 <= i - s < len(wr):
                    w = max(w, a_ + wr[i - s] + 0.12)
            n = max(len(izq), s + len(der), 1)
            clave = (round(w / 0.2), n)
            if mejor is None or clave < mejor[0]:
                mejor = (clave, w, s, n)
        _, w, b.s, b.n = mejor
        b.h = b.n * PASO_PIN + 2 * MARGEN_CAJA
        b.w = max(0.55, w)
        b.wtxt = max(b.w, ancho_texto(c, FP_NOM), ancho_texto(b.vlnv, FP_VLNV))
        b.rec = _lineas(b.rec, b.wtxt)
        b.wtxt = max([b.wtxt] + [ancho_texto(x, FP_VLNV) for x in b.rec])

    # alturas de columna y posición vertical (centradas)
    def alto_celda(b):
        return ALTO_NOM + b.h + ALTO_LIN * (1 + len(b.rec)) + SEP_CELDAS
    altos = [sum(alto_celda(cajas[c]) for c in filas[k]) for k in range(ncol)]
    H0 = max(altos + [0.5])
    arriba = 0.12 + (0.22 if titulo else 0)
    for k in range(ncol):
        y = arriba + (H0 - altos[k]) / 2
        for c in filas[k]:
            b = cajas[c]
            b.y = y + ALTO_NOM          # borde superior de la caja
            y += alto_celda(b)

    # orden de los terminales en cada borde: por la altura de lo que hay al otro lado; relojes y resets abajo
    def y_term_aprox(t):
        c, n = t
        if c == "<puerto>":
            return 0.0
        b = cajas.get(c)
        return b.y + b.h / 2 if b else 0.0
    for c, b in cajas.items():
        def clave_izq(n):
            otros = [y_term_aprox(a["de"]) for a in ars if a["a"] == (c, n)]
            return (ORDEN_TIPO[m["term"][(c, n)]["tipo"]] >= 3, sum(otros) / len(otros) if otros else 0, n)

        def clave_der(n):
            otros = [y_term_aprox(a["a"]) for a in ars if a["de"] == (c, n)]
            return (ORDEN_TIPO[m["term"][(c, n)]["tipo"]] >= 3, sum(otros) / len(otros) if otros else 0, n)
        b.izq.sort(key=clave_izq)
        b.der.sort(key=clave_der)

    def y_pin(b, lado, n):
        k = b.izq.index(n) if lado == "izq" else b.der.index(n) + b.s
        return b.y + MARGEN_CAJA + (k + 0.5) * PASO_PIN

    # redes: agrupar aristas por conductor
    por_red = defaultdict(list)
    for a in ars:
        por_red[a["de"]].append(a)

    def col_de(t, conductor):
        if t[0] == "<puerto>":
            return -1 if conductor else ncol
        return col[t[0]]

    # carriles por hueco (hueco g: entre la columna g y la g+1; -1 a la izquierda de la 0) y calles
    carriles = defaultdict(list)    # g -> [clave de red]
    calles = []
    plan = {}
    for d, lista in sorted(por_red.items(), key=lambda kv: (ORDEN_TIPO[kv[1][0]["tipo"]], str(kv[0]))):
        cd = col_de(d, True)
        huecos = sorted({col_de(a["a"], False) - 1 for a in lista})
        directa = huecos == [cd]
        usa = set(huecos) | {cd}
        for g in sorted(usa):
            carriles[g].append(d)
        if not directa:
            calles.append(d)
        plan[d] = (cd, huecos, directa)

    # anchos: márgenes de puertos, columnas y huecos
    wp_izq = max([ancho_texto(p) for p in p_izq] + [0]) + (0.25 if p_izq else 0.05)
    wp_der = max([ancho_texto(p) for p in p_der] + [0]) + (0.25 if p_der else 0.05)
    wcol = [max([cajas[c].wtxt for c in filas[k]] + [0.5]) for k in range(ncol)]
    paso_c = PASO_CARRIL if vista != "relojes" else 0.05   # muchos carriles finos: algo más juntos
    whueco = {g: max(HUECO_MIN if vista != "relojes" else 0.18, (len(carriles[g]) + 1) * paso_c)
              for g in range(-1, ncol)}
    x = wp_izq
    xcol, xhueco = {}, {}
    xhueco[-1] = x
    x += whueco[-1]
    for k in range(ncol):
        xcol[k] = x
        x += wcol[k]
        xhueco[k] = x
        x += whueco[k]
    W = x + wp_der
    for k in range(ncol):
        for c in filas[k]:
            b = cajas[c]
            b.x = xcol[k] + (wcol[k] - b.w) / 2

    def x_carril(g, d):
        return xhueco[g] + (carriles[g].index(d) + 1) * whueco[g] / (len(carriles[g]) + 1)

    # posición de cada terminal y de cada puerto externo
    y_abajo = arriba + H0
    for k in range(ncol):
        for c in filas[k]:
            b = cajas[c]
            y_abajo = max(y_abajo, b.y + b.h + ALTO_LIN * (1 + len(b.rec)))
    pos = {}
    for c, b in cajas.items():
        for n in b.izq:
            pos[(c, n)] = (b.x, y_pin(b, "izq", n))
        for n in b.der:
            pos[(c, n)] = (b.x + b.w, y_pin(b, "der", n))

    def y_puerto(n, lado):
        otros = [pos[a["a"]][1] for a in ars if a["de"] == ("<puerto>", n) and a["a"] in pos] if lado == "izq" else \
                [pos[a["de"]][1] for a in ars if a["a"] == ("<puerto>", n) and a["de"] in pos]
        return sum(otros) / len(otros) if otros else arriba
    for lista, lado in ((p_izq, "izq"), (p_der, "der")):
        ys = sorted(((y_puerto(n, lado), n) for n in lista))
        ult = -1
        for y, n in ys:
            y = max(y, ult + PASO_PIN * 1.4)
            ult = y
            pos[("<puerto>", n)] = (wp_izq - 0.06 if lado == "izq" else W - wp_der + 0.06, y)

    y_calle = {d: y_abajo + 0.12 + i * paso_c for i, d in enumerate(calles)}
    y_fin = y_abajo + 0.12 + len(calles) * paso_c

    def ruta(a):
        """Polilínea de una arista: salida al carril de su hueco, calle si salta columnas, carril y llegada."""
        d, r = a["de"], a["a"]
        cd, huecos, directa = plan[d]
        x0, y0 = pos[d]
        x1, y1 = pos[r]
        g = col_de(r, False) - 1
        xs = x_carril(cd, d)
        if directa or g == cd:
            if directa and abs(y0 - y1) < 1e-6:
                return [(x0, y0), (x1, y1)]
            return [(x0, y0), (xs, y0), (xs, y1), (x1, y1)]
        yc, xg = y_calle[d], x_carril(g, d)
        return [(x0, y0), (xs, y0), (xs, yc), (xg, yc), (xg, y1), (x1, y1)]

    # orden de los carriles de cada hueco: si una red sale a la altura a la que otra llega a la columna siguiente,
    # el carril de la que sale va a la izquierda; si no, sus dos tramos horizontales se montarían uno sobre otro
    for g in list(carriles):
        salen = [(pos[d][1], d) for d in carriles[g] if plan[d][0] == g]
        llegan = [(pos[a["a"]][1], a["de"]) for a in ars if col_de(a["a"], False) - 1 == g]
        antes = defaultdict(set)
        for ys, A in salen:
            for yl, Bn in llegan:
                if A != Bn and abs(ys - yl) < 1e-6:
                    antes[Bn].add(A)
        if antes:
            orden, hechos, lista = [], set(), list(carriles[g])
            while lista:
                k = next((i for i, n in enumerate(lista) if antes[n] <= hechos | {n} or
                          not (antes[n] & set(lista))), 0)
                n = lista.pop(k)
                orden.append(n)
                hechos.add(n)
            carriles[g] = orden
    rutas = [(a, ruta(a)) for a in ars]
    tramos = tramos_compartidos(rutas)
    for p in tramos:
        print(f"bd_dibujo: {p['texto']} {p['detalle']}", file=sys.stderr)

    # ---------------------------------------------------------------- dibujo
    alto_ley = 0.36 if leyenda else 0
    filas_tabla = [d for d in bd.get("direcciones", []) if not d.get("excluido")] if tabla else []
    alto_tabla = (0.3 + 0.15 * (len(filas_tabla) + 1)) if filas_tabla else 0
    H = y_fin + 0.08 + alto_ley + alto_tabla + 0.06
    if W > ancho_max + 1e-6:
        print(f"bd_dibujo: el dibujo mide {W:.2f} in y no cabe en {ancho_max} in: usa otra vista o parte el diseño",
              file=sys.stderr)
    fig = plt.figure(figsize=(W, H))
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, W)
    ax.set_ylim(H, 0)
    ax.axis("off")
    fig._bd_tramos = tramos       # herramientas/solapes.py los cuenta como problemas
    if titulo:
        ax.text(0.05, 0.08, titulo, ha="left", va="top", fontproperties=FP_NOM)

    def color_arista(a):
        return GRIS_VIEJO if mp is not None and (a["de"], a["a"]) in viejas else "k"
    # las viejas primero, para que las nuevas queden encima
    for a in sorted(ars, key=lambda a: color_arista(a) == "k"):
        d = a["de"]
        pts = ruta(a)
        col_ = color_arista(a)
        ax.plot([p[0] for p in pts], [p[1] for p in pts], color=col_, lw=LW[a["tipo"]], ls=LS[a["tipo"]],
                solid_capstyle="butt", solid_joinstyle="miter", zorder=2 if col_ == "k" else 1)
        if len(por_red[d]) > 1:    # punto de unión donde la red se reparte
            for (px, py) in pts[1:-1]:
                ax.plot([px], [py], "o", ms=2.0, color=col_, zorder=3)

    for c, b in cajas.items():
        vieja = mp is not None and c in celdas_viejas
        ct = GRIS_VIEJO if vieja else "k"
        fc = "0.82" if _es_proc(b.cel) else ("0.92" if _propio(b.cel) else "white")
        ax.add_patch(Rectangle((b.x, b.y), b.w, b.h, fc=fc, ec=ct, lw=0.9, zorder=4))
        cx = b.x + b.w / 2
        ax.text(cx, b.y - 0.03, c, ha="center", va="bottom", fontproperties=FP_NOM, color=ct, zorder=5)
        ax.text(cx, b.y + b.h + 0.025, b.vlnv, ha="center", va="top", fontproperties=FP_VLNV, color=ct, zorder=5)
        for i, lin in enumerate(b.rec):
            ax.text(cx, b.y + b.h + 0.025 + ALTO_LIN * (i + 1), lin, ha="center", va="top",
                    fontproperties=FP_VLNV, color=ct, zorder=5)
        for lado, lista in (("izq", b.izq), ("der", b.der)):
            for n in lista:
                t = m["term"][(c, n)]
                xp, yp = pos[(c, n)]
                ctp = GRIS_VIEJO if mp is not None and (c, n) in term_viejos else "k"
                if t["tipo"] == "intf":
                    q = CUADRO
                    ax.add_patch(Rectangle((xp - q / 2, yp - q / 2), q, q, fc="white", ec=ctp, lw=0.6, zorder=6))
                    ax.plot([xp - q * 0.32, xp + q * 0.32], [yp, yp], color=ctp, lw=0.6, zorder=7)
                    ax.plot([xp, xp], [yp - q * 0.32, yp + q * 0.32], color=ctp, lw=0.6, zorder=7)
                dx = 0.075 if lado == "izq" else -0.075
                ax.text(xp + dx, yp, t["etq"], ha="left" if lado == "izq" else "right", va="center",
                        fontproperties=FP_PIN, color=ctp, zorder=5)

    for (c, n), (xp, yp) in pos.items():
        if c != "<puerto>":
            continue
        izq = xp < W / 2
        p = m["puertos"][n]
        vieja = mp is not None and n in mp["puertos"]
        ct = GRIS_VIEJO if vieja else "k"
        L, h = 0.14, 0.09
        x0 = xp - L if izq else xp
        if p.get("remoto"):    # el otro extremo está en otra figura: un círculo abierto, no un puerto de Vivado
            from matplotlib.patches import Circle
            ax.add_patch(Circle((x0 + L / 2, yp), 0.035, fc="white", ec=ct, lw=0.7, zorder=6))
            ax.text(x0 - 0.04 if izq else x0 + L + 0.04, yp, n, ha="right" if izq else "left", va="center",
                    fontproperties=FP_PIN, color=ct, zorder=5, style="italic")
            continue
        forma = [(x0, yp - h / 2), (x0 + L * 0.65, yp - h / 2), (x0 + L, yp), (x0 + L * 0.65, yp + h / 2),
                 (x0, yp + h / 2)]
        ax.add_patch(Polygon(forma, closed=True, fc="white" if not p["intf"] else "0.85", ec=ct,
                             lw=1.1 if p["intf"] else 0.7, zorder=6))
        ax.text(x0 - 0.04 if izq else x0 + L + 0.04, yp, n, ha="right" if izq else "left", va="center",
                fontproperties=FP_PIN, color=ct, zorder=5)

    y = y_fin + 0.12
    if leyenda:
        tipos = sorted({a["tipo"] for a in ars}, key=ORDEN_TIPO.get)
        nombres = {"intf": "interfaz", "dato": "hilo", "intr": "interrupción", "clk": "reloj", "rst": "reset"}
        items = [(t, nombres[t]) for t in tipos if not (t == "intr" and "dato" in tipos)]
        if mp is not None:
            items.append(("viejo", "gris: ya estaba"))
        if any(p.get("remoto") for p in m["puertos"].values()):
            items.append(("remoto", "○ celda/pin: en la otra figura"))
        xl = 0.08
        for t, nom in items:
            if t == "remoto":
                ax.text(xl, y, nom, ha="left", va="center", fontproperties=FP_PIN)
                xl += ancho_texto(nom) + 0.2
                continue
            if t == "viejo":
                ax.plot([xl, xl + 0.28], [y, y], color=GRIS_VIEJO, lw=1.7)
            else:
                ax.plot([xl, xl + 0.28], [y, y], color="k", lw=LW[t], ls=LS[t], solid_capstyle="butt")
            ax.text(xl + 0.34, y, nom, ha="left", va="center", fontproperties=FP_PIN)
            xl += 0.34 + ancho_texto(nom) + 0.2
        y += alto_ley - 0.12
    if filas_tabla:
        _tabla(ax, filas_tabla, y + 0.06, W, bd.get("titulo_tabla", "Mapa de direcciones (editor de direcciones de Vivado)"))
    if png is not None:
        Path(png).parent.mkdir(parents=True, exist_ok=True)
        fig.savefig(png, dpi=300)
        plt.close(fig)
    return fig


def dibujar_partido(bd: dict, png_base, vista: str = "relojes", ancho_max: float = 4.9, alto_max: float = 6.4,
                    grupos: list | None = None, **kw) -> list:
    """Parte en varias figuras un diseño que no cabe en ancho_max. Si cabe entero, una figura. Si no, la primera
    lleva el procesador y las celdas de reloj y reset (la generación, con los relojes que vuelven al procesador), y
    las siguientes, las celdas de reloj y reset con las demás, repartidas en orden de columna, tantas por figura como
    quepan (el reparto) a lo ancho y a lo alto (el maquetador no pasa de 6,6 in de alto sin reducir la letra).
    grupos: el reparto a mano (listas de celdas sin las de reloj y reset). Escribe png_base-1.png, png_base-2.png… y devuelve [(ruta, celdas, ancho)]."""
    m = modelo(bd)
    col = columnas(bd, m)
    infra = sorted(_infra(m))
    procs = sorted(c for c in m["celdas"] if _es_proc(m["celdas"][c]))
    resto = sorted((c for c in m["celdas"] if c not in infra and c not in procs), key=lambda c: (col[c], c))

    def con_frecuencias(si, *a, **k):
        """En las figuras del reparto la frecuencia ya está en la de la generación: se quita y se gana ancho."""
        global FRECUENCIAS
        antes, FRECUENCIAS = FRECUENCIAS, si
        try:
            return dibujar(*a, **k)
        finally:
            FRECUENCIAS = antes

    def ancho(celdas, frec=False):
        f = con_frecuencias(frec, bd, None, vista=vista, celdas=celdas, ancho_max=1e9, exteriores_de=resto, **kw)
        w, h = f.get_size_inches()
        plt.close(f)
        return w if h <= alto_max else 1e9
    if grupos is not None:
        grupos = [procs + infra] + [infra + list(g) for g in grupos]
    elif ancho(procs + infra + resto, FRECUENCIAS) <= ancho_max:
        grupos = [procs + infra + resto]
    else:
        grupos, actual = [procs + infra], []
        for c in resto:
            if actual and ancho(infra + actual + [c]) > ancho_max:
                grupos.append(infra + actual)
                actual = []
            actual.append(c)
        if actual:
            grupos.append(infra + actual)
    out = []
    base = Path(png_base)
    for i, celdas in enumerate(grupos, 1):
        ruta = base.with_name(f"{base.stem}-{i}.png") if len(grupos) > 1 else base
        f = con_frecuencias(FRECUENCIAS if i == 1 else False, bd, ruta, vista=vista, celdas=celdas,
                            ancho_max=ancho_max, exteriores_de=resto, **kw)
        out.append((ruta, celdas, round(float(f.get_size_inches()[0]), 2)))
    return out


def tramos_compartidos(rutas, minimo=0.01):
    """Pares de redes distintas con un tramo horizontal o vertical en común (una línea montada sobre otra)."""
    segs = []
    for a, pts in rutas:
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            if abs(ya - yb) < 1e-9:
                segs.append((a["de"], "h", round(ya, 6), min(xa, xb), max(xa, xb), a))
            elif abs(xa - xb) < 1e-9:
                segs.append((a["de"], "v", round(xa, 6), min(ya, yb), max(ya, yb), a))
    out, vistos = [], set()
    for i in range(len(segs)):
        for j in range(i + 1, len(segs)):
            si, sj = segs[i], segs[j]
            if si[0] == sj[0] or si[1] != sj[1] or abs(si[2] - sj[2]) > 1e-6:
                continue
            if min(si[4], sj[4]) - max(si[3], sj[3]) > minimo:
                k = tuple(sorted((si[5]["red"], sj[5]["red"])))
                if k not in vistos:
                    vistos.add(k)
                    out.append({"tipo": "tramo", "texto": si[5]["red"],
                                "detalle": f"comparte un tramo con la red {sj[5]['red']}"})
    return out


# ------------------------------------------------------------------ mapa de direcciones
def _tam(r: int) -> str:
    for u, n in (("GiB", 2 ** 30), ("MiB", 2 ** 20), ("KiB", 2 ** 10)):
        if r >= n and r % n == 0:
            return f"{r // n} {u}"
    return f"{r} B"


def _hex(v: int) -> str:
    h = f"{v:08X}" if v < 2 ** 32 else f"{v:010X}"
    return "0x" + "_".join(h[max(0, i - 4):i] for i in range(len(h), 0, -4)[::-1])


def filas_direcciones(bd: dict) -> list[tuple[str, str, str, str, str]]:
    """(maestro, esclavo, base, tamaño, última) de cada segmento asignado, en orden de maestro y base."""
    out = []
    for d in bd.get("direcciones", []):
        if d.get("excluido") or not d.get("desplazamiento"):
            continue
        o, r = int(d["desplazamiento"], 16), int(d["rango"], 16)
        esc = d.get("esclavo") or d["segmento"].removeprefix("SEG_")
        out.append((d["maestro"], esc, _hex(o), _tam(r), _hex(o + r - 1)))
    return sorted(out, key=lambda f: (f[0], f[2]))


def tabla_markdown(bd: dict) -> str:
    lin = ["| Maestro | Esclavo | Base | Tamaño | Última |", "|---|---|---|---|---|"]
    lin += [f"| `{a}` | `{b}` | `{c}` | {d} | `{e}` |" for a, b, c, d, e in filas_direcciones(bd)]
    return "\n".join(lin)


def _tabla(ax, filas, y, W, titulo):
    fs = filas_direcciones({"direcciones": filas})
    cab = ("Maestro", "Esclavo", "Base", "Tamaño", "Última")
    anchos = [max([ancho_texto(f[i]) for f in fs] + [ancho_texto(cab[i], FP_NOM)]) + 0.14 for i in range(5)]
    x0 = 0.08
    ax.text(x0, y, titulo, ha="left", va="top",
            fontproperties=FP_NOM)
    y += 0.2
    xs = [x0]
    for a in anchos[:-1]:
        xs.append(xs[-1] + a)
    for k, fila in enumerate([cab] + fs):
        for i, v in enumerate(fila):
            ax.text(xs[i], y + 0.15 * k, v, ha="left", va="center", fontproperties=FP_NOM if k == 0 else FP_PIN)
    ax.plot([x0, xs[-1] + anchos[-1]], [y + 0.075, y + 0.075], color="k", lw=0.5)


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    bd = cargar(argv[0])
    if "--markdown" in argv:
        print(tabla_markdown(bd))
        return 0

    def op(n, defecto=None):
        return argv[argv.index(n) + 1] if n in argv else defecto
    rec = None
    if op("--recursos"):
        ev = cargar(op("--recursos"))
        rec = ev.get("bloques", ev)
    if "--partir" in argv:
        for ruta, celdas, w in dibujar_partido(bd, argv[1], vista=op("--vista", "relojes"),
                                               ancho_max=float(op("--ancho", 4.9)), recursos=rec):
            print(ruta, f"{w} in", " ".join(celdas))
        return 0
    dibujar(bd, argv[1], previo=cargar(op("--previo")) if op("--previo") else None, vista=op("--vista", "todo"),
            recursos=rec, tabla="--tabla" in argv, titulo=op("--titulo"), ancho_max=float(op("--ancho", 5.5)))
    print(argv[1])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
