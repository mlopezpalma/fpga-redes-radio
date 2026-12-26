"""Experimento de los prompts nuevos del Libro-024 (2026-12-24): IP, integración y ejercicios, con los modelos locales.

Los prompts de ia/prompts/*.json de tipo «ip», «integracion» y «ejercicio» (los de tipo «nucleo» ya los midió
ia/experimento.py en el capítulo 18). Mismas reglas que aquel arnés, cuyas piezas reutiliza (import experimento):
  - el modelo recibe solo el prompt y los adjuntos que nombra (bancos de tb/, modelo.py, registros.yaml, la cabecera
    de formato de herramientas/ip.py, las cabeceras C generadas), nunca el RTL del libro ni su ip.yaml;
  - hasta INTENTOS intentos, devolviéndole los errores del juez;
  - reanudable: una tripleta (modelo, id, semilla) con registro.json completo no se repite;
  - todo lo que ejecuta código generado va con el tope de memoria de experimento._ejecuta (8 GB, sin swap; si el tope
    no se aplica, no arranca nada) y espera a tener 20 GB disponibles;
  - cada generación de ollama y cada juez de Vivado o Vitis HLS se hace con el cerrojo de Vivado (flock en
    CERROJO), porque otros agentes usan Vivado a la vez.

Jueces (campo «juez» del prompt y forma de lo pedido):
  ejercicio            el banco cocotb de soluciones/NN-eK (experimento.ejecuta, con su clasificación de fallos;
                       sin la síntesis ECP5 del cap. 18, que no hace falta para el recuento);
  ip, ip.yaml          herramientas/ip.py hdl/NNx --banco en un repositorio aislado (copia de herramientas/, el diseño
                       copiado con el ip.yaml generado, el resto enlazado) y, además, que el mapa de registros, los
                       flujos, los conduits y la interrupción sean los que pide el prompt (frente a la IP del libro)
                       y que la prueba cubra lo que cubre la del libro: el banco de la IP solo compara la IP consigo
                       misma, así que un mapa equivocado pasaría;
  ip, envoltorio       el envoltorio <n>_axi.v generado, con el núcleo del libro, por el banco de la IP (variante AXI);
  ip, HLS (11a)        ip.py --hls y --banco con el ip.yaml generado (la top C++ la escribe ip.py desde «hls»);
  integracion vivado   el Tcl generado en Vivado 2024.2 con la IP del libro empaquetada: sin errores, con la IP en el
                       diseño, validate_bd_design y la dirección de la IP dentro de la ventana de M_AXI_HPM0_FPD;
  integracion gcc      gcc -std=c99 -Wall -Werror [-Wextra] -c contra la cabecera generada, y además: incluye la
                       cabecera, define las funciones con tipo que nombra el prompt y no escribe a mano desplazamientos
                       ni máscaras que la cabecera ya define.

Tipos de fallo: los del cap. 18 para los ejercicios (sintaxis, no sintetizable, reset, latencia, signo, anchura, otro)
y, para IP e integración, TIPOS_IP y TIPOS_INTEGRACION. Evidencia: evidencia/ia24-experimento.json (todas las
ejecuciones) y evidencia/ia24-prompts.json ({id: {"fallos": texto, "pasa": "x de y", ...}}, lo que lee
calculos/ia24.py). El texto de «fallos» sale del recuento de tipos (texto_fallos), no se escribe a mano.

Uso (desde repo/):
  ~/.venvs/fpga/bin/python ia/experimento24.py                 # semilla 1 de todo, aviso, y luego semillas 2 y 3
  ~/.venvs/fpga/bin/python ia/experimento24.py --semillas 1 --ids 21a-pwm-axil-ip --modelos qwen2.5-7b
  ~/.venvs/fpga/bin/python ia/experimento24.py --resumen       # solo rehace las dos evidencias
  --antes id1,id2  esos prompts primero. Si este fichero o experimento.py cambian, el proceso se recarga solo
  (os.execv) antes del prompt siguiente y sigue donde iba.
"""
from __future__ import annotations

import ast
import collections
import fcntl
import json
import os
import re
import shutil
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experimento as X  # noqa: E402

REPO, IA = X.REPO, X.IA
GENERADO = IA / "generado24"
CONSTR = REPO / ".construccion" / "ia24"
CERROJO = Path(os.environ.get("VIVADO_LOCK", "/tmp/claude-1000/-home-manuel-proyectos-fabrica-agentes/"
                              "bd711d3f-4113-429e-b675-5dc0a85ce8e2/scratchpad/vivado.lock"))
AVISO_SEMILLA1 = CERROJO.parent / "ia24-semilla1-lista"
VIVADO = Path("/tools/Xilinx2/Vivado/2024.2/bin/vivado")
EV_EXP = REPO / "evidencia" / "ia24-experimento.json"
EV_PROMPTS = REPO / "evidencia" / "ia24-prompts.json"
REGISTRO_ERRORES = CONSTR / "errores-del-experimento.log"
TIPOS_NUEVOS = ("ejercicio", "ip", "integracion", "sistema")
ORDEN_TIPO = {"ejercicio": 0, "ip": 1, "integracion": 2, "sistema": 3}
INTENTOS = X.INTENTOS
TIEMPO_BANCO_IP = 300        # s por variante del banco de la IP: un esclavo AXI que no responde cuelga el banco

# lo que no se puede juzgar con un banco automático: el modelo escribe el banco (y el juez sería el propio banco)
NO_JUZGABLES = {
    "03-e9-sincronizador-3": "el modelo escribe el modelo de dos relojes y el banco, y el juez sería ese mismo banco",
    "09-e10-arbitro-n5": "el modelo escribe el banco y las propiedades de SymbiYosys; el juez sería ese mismo banco",
    "18-e6-frontera": "el modelo escribe una prueba que debe cazar mutantes que el repositorio no tiene",
    "23-e10-can-sjw1": "el modelo escribe el banco, y el juez sería ese mismo banco",
    "21-e10-polaridad": "pide cambiar registros.yaml y regenerar con genera.py, varios ficheros a la vez",
}
PARCIALES = {
    "57-e9-rf64": "solo se juzga el envoltorio Verilog: la red de hls4ml es la de la solución",
    "57-e10-w6": "solo se juzga el envoltorio Verilog: la red de hls4ml es la de la solución",
    "11a-ip": "solo se juzga el ip.yaml: la top C++ la escribe ip.py desde la sección hls",
}

TIPOS_IP = ["ip.yaml ilegible", "ip.yaml rechazado", "RTL de la IP no compila", "apretón AXI", "mapa de registros mal",
            "w1c", "interrupción", "tready o contrapresión", "datos del flujo", "conduit", "secuencia",
            "interfaces distintas", "prueba incompleta", "sintaxis", "memoria agotada al simular"]
TIPOS_INTEGRACION = ["Tcl con error", "IP inexistente", "puerto inexistente", "Tcl que no valida",
                     "dirección fuera del rango", "C que no compila", "nombre que no está en la cabecera",
                     "sin la cabecera", "función pedida que falta", "máscara o dirección a mano",
                     "memoria agotada al validar", "memoria agotada al compilar"]
# sistemas de varias IP (sistemas/SN, herramientas/sistema.py; juez_sistema), 2026-12-26
TIPOS_SISTEMA = ["Tcl con error", "IP inexistente", "puerto inexistente", "flujo sin conectar", "Tcl que no valida",
                 "dirección fuera del rango", "interrupción sin conectar", "memoria agotada al validar"]

SISTEMA = {
    "yaml": "Eres un ingeniero de FPGA. Responde con el fichero ip.yaml completo en un único bloque ```yaml```, sin "
            "nada fuera del bloque.",
    "hls_ip": "Eres un ingeniero de FPGA. Responde con el fichero ip.yaml completo en un bloque ```yaml``` y con la "
              "función top en C++ en un bloque ```cpp```, sin nada fuera de los bloques.",
    "verilog": X.SISTEMA["verilog"],
    "tcl": "Eres un ingeniero de FPGA. Responde con el script Tcl completo para Vivado en un único bloque ```tcl```, "
           "sin nada fuera del bloque.",
    "c": "Eres un ingeniero de sistemas empotrados. Responde con el fichero C completo en un único bloque ```c```, sin "
         "nada fuera del bloque.",
    "parametros": "Eres un ingeniero de FPGA. Responde con la línea parametros: del fpga.yaml en un único bloque "
                  "```yaml```, sin nada fuera del bloque.",
}
ETIQUETAS = {"yaml": ("yaml", "yml", ""), "verilog": X.ETIQUETAS["verilog"], "tcl": ("tcl", ""), "c": ("c", "h", ""),
             "cpp": ("cpp", "c++", "")}


# ---------------------------------------------------------------- prompts
def prompts() -> list[dict]:
    return sorted((p for p in X.prompts() if p.get("tipo") in TIPOS_NUEVOS),
                  key=lambda e: (ORDEN_TIPO[e["tipo"]], int(e["capitulo"]), e["id"]))


def juez_de(e: dict) -> str:
    t, p = e["tipo"], e["prompt"]
    if t == "ejercicio":
        return "parametros" if e["id"] == "32-e10-svga" else "banco"
    if t == "sistema":
        return "sistema"
    if t == "ip":
        if e.get("juez") == "vivado":      # IP compuesta (58b, la DPU): la juzga ip_vivado.py
            return "ip-compuesta"
        if p.startswith("Escribe en C++"):
            return "ip-hls"
        if re.match(r"Escribe en (Verilog|SystemVerilog)", p):
            return "ip-envoltorio"
        return "ip-yaml"
    return e.get("juez") or ("vivado" if "Tcl" in p[:40] else "gcc")


SALIDA = {"ip-yaml": "yaml", "ip-hls": "hls_ip", "ip-envoltorio": "verilog", "vivado": "tcl", "gcc": "c",
          "parametros": "parametros", "ip-compuesta": "yaml", "sistema": "tcl"}
# la IP de la DPU (licencia de AMD, fuera del repositorio): DPU_IP, como en hdl/58b-dpu-kv260/vivado/construir.py
DPU_IP = os.environ.get("DPU_IP", str(REPO / ".construccion" / "58b-kv260" / "ip"))


def _doc_ip(diseno: Path) -> dict:
    """doc/ip.json de la IP del libro; en una IP compuesta (sin ip/), la VLNV de su evidencia de ip_vivado.py."""
    f = diseno / "ip" / "doc" / "ip.json"
    if f.is_file():
        return json.loads(f.read_text(encoding="utf-8"))
    ev = REPO / "evidencia" / f"{diseno.name}-ip.json"
    if ev.is_file():
        d = json.loads(ev.read_text(encoding="utf-8"))
        return {"vlnv": d.get("vlnv"), "nombre": (d.get("vlnv") or "::_").split(":")[2].rsplit("_axi", 1)[0],
                "compuesta": True}
    return {}


def _cabecera_ip_py() -> str:
    return ast.get_docstring(ast.parse((REPO / "herramientas" / "ip.py").read_text(encoding="utf-8"))) or ""


def adjuntos(e: dict) -> list[tuple[str, str]]:
    """Lo que un lector adjuntaría: los ficheros que el prompt nombra (bancos, modelo.py, registros.yaml, cabeceras C,
    la cabecera de formato de herramientas/ip.py), nunca rtl/, el ip.yaml del libro ni las fuentes que son la
    respuesta (generador.py, genera.py, fir.cpp de un ejercicio). A los prompts de IP se les da siempre la cabecera
    de ip.py (el formato) y a los de gcc la cabecera C generada de la IP (el juez compila contra ella)."""
    p, tipo, diseno = e["prompt"], e.get("tipo"), REPO / e["banco"]
    res, vistos = [], set()

    def pon(nombre, ruta=None, texto=None):
        clave = str(ruta or nombre)
        if clave in vistos:
            return
        vistos.add(clave)
        res.append((nombre, texto if texto is not None else ruta.read_text(encoding="utf-8", errors="replace")))

    juez = juez_de(e)
    if juez.startswith("ip-") or "herramientas/ip.py" in p:
        if juez != "vivado" and juez != "gcc":
            pon("herramientas/ip.py (cabecera: el formato de ip.yaml)", texto=_cabecera_ip_py())
    for n in re.findall(r"[\w./-]+\.(?:py|h|cpp|yaml)\b", p):
        if n.endswith("ip.yaml") or n.startswith("herramientas/") or Path(n).name in ("generador.py", "genera.py"):
            continue
        if Path(n).name == "fir.cpp" and tipo != "ip":
            continue
        cands = [REPO / n] if n.startswith(("hdl/", "soluciones/")) else \
            [diseno / n, diseno / "tb" / n, diseno / "hls" / n, diseno / "ip" / n, diseno / "ip" / "sw" / n,
             diseno / "sw" / n]
        for c in cands:
            if c.is_file() and "/rtl/" not in str(c) and "/ip/rtl/" not in str(c):
                pon(n, c)
                break
    if "modelo" in p and (diseno / "modelo.py").is_file() and not any(n.endswith("modelo.py") for n, _ in res):
        pon("modelo.py", diseno / "modelo.py")
    if juez == "gcc":
        d = _doc_ip(diseno)
        h = diseno / "ip" / "sw" / f"{d.get('nombre', '')}.h"
        if h.is_file() and not any(Path(n).name == h.name for n, _ in res):
            pon(f"{h.name}", h)
    return res


def mensaje_inicial(e: dict) -> str:
    texto = e["prompt"]
    adj = adjuntos(e)
    if adj:
        texto += "\n\nAdjuntos:\n"
        for n, c in adj:
            leng = {".py": "python", ".yaml": "yaml", ".h": "c", ".cpp": "cpp"}.get(Path(n.split(" ")[0]).suffix,
                                                                                 "python" if "ip.py" in n else "")
            texto += f"\n--- {n} ---\n```{leng}\n{c}\n```\n"
    return texto


# ---------------------------------------------------------------- modelo local, con el cerrojo de Vivado
class Cerrojo:
    """flock(2) sobre CERROJO, el mismo que toma `flock` en la línea de órdenes y herramientas/ip.py; antes y
    después de tomarlo se espera a tener 20 GB disponibles."""

    def __enter__(self):
        X.espera_memoria()
        self.f = open(CERROJO, "a")
        t0 = time.time()
        fcntl.flock(self.f, fcntl.LOCK_EX)
        self.espera = round(time.time() - t0, 1)
        X.espera_memoria()
        return self

    def __exit__(self, *a):
        fcntl.flock(self.f, fcntl.LOCK_UN)
        self.f.close()


_pide_original = X.pide


def pide(modelo: str, mensajes: list[dict], semilla: int) -> dict:
    with Cerrojo() as c:
        r = _pide_original(modelo, mensajes, semilla)
    r["espera_cerrojo"] = c.espera
    return r


_hls_original = X.hls


def hls_con_cerrojo(copia, cfg, dir_c):
    with Cerrojo():
        return _hls_original(copia, cfg, dir_c)


_simula_original = X.simula


def simula_sin_ecp5(copia, dir_c, tiempo, sintesis=False, vcd=False):
    if sintesis:     # la síntesis ECP5 del cap. 18 (recursos frente al humano) no hace falta aquí
        return {"ecp5": {"error": "omitida en el experimento de ia24"}}
    return _simula_original(copia, dir_c, tiempo, vcd=vcd)


_lenguaje_original = X.lenguaje


def lenguaje(p: str) -> str:
    """El de experimento.lenguaje, salvo los ejercicios de hls4ml (57-e9, 57-e10): nombran Vitis HLS al principio,
    pero lo que el modelo escribe es el envoltorio Verilog."""
    if re.search(r"escribe el envoltorio Verilog", p, re.I):
        return "verilog"
    return _lenguaje_original(p)


def _engancha_experimento() -> None:
    """experimento.ejecuta, con lo de este experimento: carpetas propias, cerrojo, adjuntos y sin síntesis ECP5."""
    X.GENERADO, X.CONSTR = GENERADO, CONSTR / "ej"
    X.pide, X.hls, X.simula = pide, hls_con_cerrojo, simula_sin_ecp5
    X.adjuntos, X.mensaje_inicial, X.lenguaje = adjuntos, mensaje_inicial, lenguaje


def extrae(texto: str, salida: str) -> str:
    if texto.count("```") % 2:       # respuesta cortada: se cierra el último bloque
        texto += "\n```"
    bloques = re.findall(r"```([\w+]*)[^\n]*\n(.*?)```", texto, re.S)
    etq = ETIQUETAS["yaml" if salida in ("hls_ip", "parametros") else salida]
    buenos = [c for t, c in bloques if t.lower() in etq]
    if salida == "verilog" and buenos:
        return X.extrae(texto, "verilog")
    if buenos:
        return max(buenos, key=len)
    return max((c for _, c in bloques), key=len) if bloques else texto


def extrae_cpp(texto: str) -> str:
    bloques = re.findall(r"```([\w+]*)[^\n]*\n(.*?)```", texto, re.S)
    return max((c for t, c in bloques if t.lower() in ETIQUETAS["cpp"]), key=len, default="")


# ---------------------------------------------------------------- repositorio aislado para ip.py
def repo_aislado(T: Path, diseno: Path, con_ip_yaml: bool) -> Path:
    """T/herramientas (copia, para que ip.py tome T como REPO), T/hdl/<diseño> (copia sin ip/ ni, si no se pide,
    ip.yaml), los demás diseños y soluciones enlazados, y T/evidencia vacía. Devuelve la carpeta del diseño."""
    if T.exists():
        shutil.rmtree(T)
    (T / "herramientas").mkdir(parents=True)
    for f in (REPO / "herramientas").iterdir():
        if f.is_file():
            shutil.copy2(f, T / "herramientas" / f.name)
    (T / "evidencia").mkdir()
    (T / "soluciones").symlink_to(REPO / "soluciones")
    (T / "hdl").mkdir()
    for d in (REPO / "hdl").iterdir():
        if d.is_dir() and d.name != diseno.name:
            (T / "hdl" / d.name).symlink_to(d)
    copia = T / "hdl" / diseno.name
    copia.mkdir()
    for f in diseno.iterdir():
        if f.name in ("ip", "__pycache__") or (f.name == "ip.yaml" and not con_ip_yaml):
            continue
        if f.is_dir():
            X._copia(f, copia / f.name)
        else:
            shutil.copy2(f, copia / f.name)
    return copia


JUEZ_IP = r'''
import os, sys
sys.path.insert(0, os.path.join(os.getcwd(), "herramientas"))
import ip as G
TOPE = int(os.environ.get("IA24_TIEMPO_BANCO", "300"))
_orig = G.ejecuta
def ejecuta(orden, cwd, tiempo=900, entorno=None):
    if orden and str(orden[0]) == "flock":       # Vivado o Vitis HLS: esperan al cerrojo, sin recorte
        return _orig(orden, cwd, tiempo, entorno)
    return _orig(orden, cwd, min(tiempo, TOPE), entorno)
G.ejecuta = ejecuta
gen = os.environ.get("IA24_ENVOLTORIO")
if gen:                                          # el envoltorio AXI generado, con el núcleo del libro
    try:
        d = G.escribe(G.REPO / sys.argv[1])
        G.escribe = lambda diseno, d_=None: d
        G.ficheros_rtl = lambda d_, v: [gen]
        r = G.banco(G.REPO / sys.argv[1], ("axi",))
    except G.ErrorIP as x:
        print(f"{sys.argv[1]}: ERROR {x}")
        sys.exit(1)
    sys.exit(0 if r["pasa"] else 1)
sys.exit(G.main(sys.argv[1:]))
'''


def _fallos_xml(T: Path, carpeta: str) -> dict[str, dict[str, str]]:
    """{variante: {caso: mensaje del fallo}} de los results.xml del banco de la IP."""
    out = {}
    for v in ("axi", "avalon", "wb"):
        d = T / ".construccion" / "ip" / carpeta / f"banco-{v}"
        xml = next(d.rglob("results.xml"), None) if d.exists() else None
        if not xml:
            continue
        casos = {}
        for c in ET.parse(xml).getroot().iter("testcase"):
            f = c.find("failure") if c.find("failure") is not None else c.find("error")
            if f is not None:
                casos[c.get("name")] = ((f.get("message") or "") + " " + (f.text or ""))[:600].strip()
        out[v] = casos
    return out


def _norm(s) -> str:
    return re.sub(r"[^a-z0-9]", "", str(s).lower())


def _en_prompt(nombre: str, prompt: str) -> bool:
    return bool(re.search(rf"(?<![\w]){re.escape(nombre)}(?![\w])", prompt, re.I))


def compara_mapa(ref: dict, gen: dict, prompt: str) -> tuple[list[str], list[str]]:
    """Diferencias de lo que pide el prompt frente a la IP del libro: (mapa, interfaces). Solo cuenta lo que el
    prompt nombra (un registro o campo que no nombra puede llamarse de otra forma) y los desplazamientos y bits solo
    si el prompt da desplazamientos (0x..)."""
    mapa, inter = [], []
    con_desp = bool(re.search(r"0x0[0-9A-Fa-f]\b|0x[1-9A-Fa-f][0-9A-Fa-f]\b", prompt))
    g_regs = {_norm(r["nombre"]): r for r in gen.get("registros", [])}
    for r in ref.get("registros", []):
        if r["nombre"] == "ID" or not _en_prompt(r["nombre"], prompt):
            continue
        g = g_regs.get(_norm(r["nombre"]))
        if not g:
            mapa.append(f"falta el registro {r['nombre']}")
            continue
        if con_desp and g["desp"] != r["desp"]:
            mapa.append(f"{r['nombre']} en 0x{g['desp']:02X}, y se pide 0x{r['desp']:02X}")
        g_c = {_norm(c["nombre"]): c for c in g["campos"]}
        for c in r["campos"]:
            if c["nombre"] == "VALOR" and len(r["campos"]) == 1:
                gc = g["campos"][0] if len(g["campos"]) == 1 else g_c.get("valor")
            elif _en_prompt(c["nombre"], prompt):
                gc = g_c.get(_norm(c["nombre"]))
            else:
                continue
            if not gc:
                mapa.append(f"falta el campo {r['nombre']}.{c['nombre']}")
                continue
            if gc["acceso"] != c["acceso"]:
                mapa.append(f"{r['nombre']}.{c['nombre']} es {gc['acceso']}, y se pide {c['acceso']}")
            if con_desp and (gc["lsb"], gc["msb"]) != (c["lsb"], c["msb"]):
                mapa.append(f"{r['nombre']}.{c['nombre']} en los bits {gc['msb']}:{gc['lsb']}, y se piden "
                            f"{c['msb']}:{c['lsb']}")
    for sentido in ("entrada", "salida"):
        g_f = {_norm(f["nombre"]) for f in (gen.get("flujos") or {}).get(sentido, [])}
        for f in (ref.get("flujos") or {}).get(sentido, []):
            if _norm(f["nombre"]) not in g_f and _en_prompt(f["nombre"], prompt) or \
                    not g_f and (ref.get("flujos") or {}).get(sentido):
                inter.append(f"falta el flujo de {sentido} {f['nombre']}")
    g_c = {_norm(c["nombre"]) for c in gen.get("conduits") or []} | {_norm(c.get("puerto", "")) for c in
                                                                     gen.get("conduits") or []}
    for c in ref.get("conduits") or []:
        if _norm(c["nombre"]) not in g_c and _norm(c.get("puerto", "")) not in g_c:
            inter.append(f"falta el conduit {c['nombre']}")
    if ref.get("interrupciones") and not gen.get("interrupciones"):
        inter.append("falta la interrupción")
    return mapa, inter


def _clase_fallo_banco(fallos: dict[str, dict[str, str]], gen: dict, envoltorio: bool) -> tuple[str, str]:
    """Tipo de fallo por los casos del banco de la IP que fallan, y el texto para el modelo."""
    todos = {(v, c): m for v, cs in fallos.items() for c, m in cs.items()}
    if not todos:
        return "", ""
    texto = "\n".join(f"[{v}] {c}: {m}" for (v, c), m in list(todos.items())[:12])
    solo_axi = fallos.get("axi") and not any(fallos.get(v) for v in ("avalon", "wb") if v in fallos) \
        and len(fallos) > 1
    w1c = {_norm(r["nombre"]) for r in gen.get("registros", []) for c in r["campos"] if c["acceso"] == "w1c"}
    orden = []
    for (v, c), m in todos.items():
        if c.startswith("registros"):
            reg = re.match(r"\s*(\w+):", m)
            if envoltorio and re.search(r"respuesta de error|Timeout|timed out|tiempo", m, re.I):
                orden.append("apretón AXI")
            elif reg and _norm(reg.group(1)) in w1c:
                orden.append("w1c")
            else:
                orden.append("mapa de registros mal")
        elif c.startswith("interrupcion"):
            orden.append("w1c" if re.search(r"borra|escribir 0|se lee 0", m) else "interrupción")
        elif c.startswith("flujo"):
            orden.append("datos del flujo" if "palabras distintas" in m else "tready o contrapresión")
        elif c.startswith("conduit"):
            orden.append("conduit")
        elif c.startswith("secuencia"):
            orden.append("secuencia")
        else:
            orden.append("mapa de registros mal")
    if solo_axi:
        return "apretón AXI", texto
    prioridad = ["apretón AXI", "mapa de registros mal", "w1c", "tready o contrapresión", "interrupción",
                 "datos del flujo", "conduit", "secuencia"]
    return min(orden, key=prioridad.index), texto


def juez_ip(e: dict, codigo: str, cpp: str, modelo: str, semilla: int, k: int, juez: str) -> dict:
    diseno = REPO / e["banco"]
    carpeta = diseno.name
    T = CONSTR / "ip" / modelo / e["id"] / f"s{semilla}-k{k}"
    envoltorio = juez == "ip-envoltorio"
    copia = repo_aislado(T, diseno, con_ip_yaml=envoltorio)
    (T / "ia24_juez_ip.py").write_text(JUEZ_IP, encoding="utf-8")
    ref = _doc_ip(diseno)
    it = {"ip_py_fecha": time.strftime("%Y-%m-%d %H:%M", time.localtime((REPO / "herramientas" / "ip.py").stat().st_mtime))}
    entorno = {"IA24_TIEMPO_BANCO": str(TIEMPO_BANCO_IP)}
    if envoltorio:
        gen_v = T / "generado" / f"{ref.get('nombre', 'ip')}_axi.v"
        gen_v.parent.mkdir()
        gen_v.write_text(codigo, encoding="utf-8")
        entorno["IA24_ENVOLTORIO"] = str(gen_v)
        ordenes = [[X.PY_FPGA, "ia24_juez_ip.py", f"hdl/{carpeta}"]]
    else:
        (copia / "ip.yaml").write_text(codigo, encoding="utf-8")
        if cpp:
            (copia / "hls").mkdir(exist_ok=True)
            (copia / "hls" / "top_generada.cpp").write_text(cpp, encoding="utf-8")
        ordenes = ([[X.PY_FPGA, "ia24_juez_ip.py", f"hdl/{carpeta}", "--hls"]] if juez == "ip-hls" else []) + \
            [[X.PY_FPGA, "ia24_juez_ip.py", f"hdl/{carpeta}", "--banco"]]
    salida = ""
    viejo = {k_: os.environ.get(k_) for k_ in entorno}
    os.environ.update(entorno)
    try:
        for orden in ordenes:
            p = X._ejecuta(orden, T, 4 * 3600 if juez == "ip-hls" or ref.get("lenguaje") == "vhdl" else 2400)
            salida += p.stdout + p.stderr
            if p.memoria_agotada:
                it.update(compila=False, pasa=False, tipo_fallo="memoria agotada al simular",
                          errores=X.MEMORIA_AGOTADA)
                return it
            if p.returncode == 124:
                salida += "\ntiempo agotado"
    finally:
        for k_, v_ in viejo.items():
            if v_ is None:
                os.environ.pop(k_, None)
            else:
                os.environ[k_] = v_
    ev_f = T / "evidencia" / f"{carpeta}-ip-banco.json"
    salida = X._rutas(salida)
    if not ev_f.exists():
        err = [l for l in salida.splitlines() if " ERROR " in l or l.startswith("ERROR")]
        if envoltorio:
            tipo = "sintaxis"
        elif re.search(r"yaml\.(scanner|parser|composer|constructor)|ScannerError|ParserError", salida):
            tipo = "ip.yaml ilegible"
        else:
            tipo = "ip.yaml rechazado"
        tb = salida[salida.rfind("Traceback"):] if "Traceback" in salida else ""
        if tb:      # al modelo, la excepción y dónde, no la pila entera
            lt = [l for l in tb.splitlines() if l.strip()]
            fin = next((i for i in range(len(lt) - 1, -1, -1) if re.match(r"[\w.]+(Error|Exception)\b", lt[i])), len(lt) - 3)
            tb = "\n".join(lt[max(0, fin - 2):])     # la excepción (con su línea y columna del YAML) y dónde
        it.update(compila=False, pasa=False, tipo_fallo=tipo,
                  errores=("\n".join(err) or tb or salida)[-X.MAX_ERRORES:])
        return it
    ev = json.loads(ev_f.read_text(encoding="utf-8"))
    it["banco"] = {v: {kk: r.get(kk) for kk in ("pasan", "fallan", "casos", "estado")} for v, r in ev["variantes"].items()}
    errores_rtl = {v: r["error"] for v, r in ev["variantes"].items() if r.get("error")}
    if any(r.get("estado") == "memoria" for r in ev["variantes"].values()):
        it.update(compila=True, pasa=False, tipo_fallo="memoria agotada al simular", errores=X.MEMORIA_AGOTADA)
        return it
    if errores_rtl:
        texto = "\n".join(f"[{v}] {X._rutas(m)[-900:]}" for v, m in errores_rtl.items())
        colgado = re.search(r"tiempo agotado|timed out", texto, re.I)
        tipo = "apretón AXI" if colgado and envoltorio else "tready o contrapresión" if colgado else \
            "sintaxis" if envoltorio else "RTL de la IP no compila"
        it.update(compila=bool(colgado), pasa=False, tipo_fallo=tipo, errores=texto[-X.MAX_ERRORES:])
        return it
    gen = _doc_ip(copia)
    fallos = _fallos_xml(T, carpeta)
    tipo, texto = _clase_fallo_banco(fallos, gen, envoltorio)
    mapa, inter = ([], []) if envoltorio else compara_mapa(ref, gen, e["prompt"])
    # la prueba del ip.yaml generado debe cubrir lo que cubre la del libro (flujos, conduits, interrupción, secuencias)
    ref_ev = REPO / "evidencia" / f"{carpeta}-ip-banco.json"
    falta_prueba = []
    if ref_ev.exists() and not envoltorio:
        casos_ref = json.loads(ref_ev.read_text(encoding="utf-8"))["variantes"].get("axi", {}).get("casos", {})
        casos_gen = set((ev["variantes"].get("axi") or {}).get("casos", {}))
        for clase in ("flujo", "conduit", "interrupcion", "secuencia"):
            if any(c.startswith(clase) for c in casos_ref) and not any(c.startswith(clase) for c in casos_gen):
                falta_prueba.append(f"la prueba no tiene ningún caso de {clase}")
    it["mapa"], it["interfaces"], it["prueba_incompleta"] = mapa, inter, falta_prueba
    it["compila"] = True
    if not tipo and inter:
        tipo = "interfaces distintas"
    if not tipo and mapa:
        tipo = "mapa de registros mal"
    if not tipo and falta_prueba:
        tipo = "prueba incompleta"
    it["pasa"] = not tipo
    it["tipo_fallo"] = tipo or None
    partes = ([f"El banco de la IP falla:\n{texto}"] if texto else []) + \
        ([("La IP no es la pedida: " + "; ".join(inter + mapa))] if inter or mapa else []) + \
        ([("Falta prueba: " + "; ".join(falta_prueba))] if falta_prueba else [])
    it["errores"] = "\n".join(partes)[-X.MAX_ERRORES:]
    return it


def juez_compuesta(e: dict, codigo: str, modelo: str, semilla: int, k: int) -> dict:
    """ip.yaml de una IP compuesta (58b): herramientas/ip_vivado.py en el repositorio aislado, con DPU_IP. Vivado lo
    toma ip_vivado.py con su propio flock: aquí no se toma el cerrojo."""
    diseno = REPO / e["banco"]
    T = CONSTR / "ip" / modelo / e["id"] / f"s{semilla}-k{k}"
    copia = repo_aislado(T, diseno, con_ip_yaml=False)
    (copia / "ip.yaml").write_text(codigo, encoding="utf-8")
    viejo = os.environ.get("DPU_IP")
    os.environ["DPU_IP"] = DPU_IP
    try:
        p = X._ejecuta([X.PY_FPGA, "herramientas/ip_vivado.py", f"hdl/{diseno.name}"], T, 4 * 3600)
    finally:
        if viejo is None:
            os.environ.pop("DPU_IP", None)
        else:
            os.environ["DPU_IP"] = viejo
    salida = X._rutas(p.stdout + p.stderr)
    it = {"ip_py_fecha": time.strftime("%Y-%m-%d %H:%M", time.localtime((REPO / "herramientas" / "ip.py").stat().st_mtime))}
    if p.memoria_agotada:
        it.update(compila=False, pasa=False, tipo_fallo="memoria agotada al validar", errores=X.MEMORIA_AGOTADA)
        return it
    ev_f = T / "evidencia" / f"{diseno.name}-ip.json"
    if not ev_f.exists():
        lt = [l for l in salida[salida.rfind("Traceback"):].splitlines() if l.strip()] if "Traceback" in salida else []
        tipo = "ip.yaml ilegible" if re.search(r"yaml\.(scanner|parser|composer)|ScannerError|ParserError", salida) \
            else "ip.yaml rechazado"
        it.update(compila=False, pasa=False, tipo_fallo=tipo,
                  errores=("\n".join(lt[-3:]) or salida)[-X.MAX_ERRORES:])
        return it
    ev = json.loads(ev_f.read_text(encoding="utf-8"))
    it.update(validado=ev.get("validado"), vlnv=ev.get("vlnv"), compila=True)
    it["pasa"] = bool(ev.get("validado"))
    it["tipo_fallo"] = None if it["pasa"] else "Tcl que no valida"
    it["errores"] = "" if it["pasa"] else ("ip_vivado.py: el diseño de bloques no valida: " +
                                           str(ev.get("error") or ev.get("error_bd") or "")[-1500:])
    return it


# ---------------------------------------------------------------- Vivado: el Tcl del diseño de bloques
TCL_JUEZ = r"""
set_param general.maxThreads 4
set __f [open {%(res)s} w]
proc __apunta {k v} { global __f; puts $__f "$k\t[string map [list "\n" " | " "\t" " "] $v]"; flush $__f }
if {![file exists {%(ip_dir)s/component.xml}] && [file exists {%(empaqueta)s}]} {
    set argv [list {%(ip_dir)s}]
    set argc 1
    if {[catch {source {%(empaqueta)s}} __m]} { __apunta error_empaqueta $__m; close $__f; exit 2 }
    catch {close_project}
}
__apunta empaquetada 1
rename exit __exit
proc exit {args} { return -code error "@@exit@@" }
# el script puede cerrar el proyecto o el diseño al terminar: el juez los necesita abiertos para mirarlos
foreach __c {close_project close_bd_design} {
    catch {auto_load $__c}
    if {[catch {rename $__c __$__c}] == 0} { proc $__c {args} {} }
}
set argv [list {%(ip_dir)s} {%(sal)s}]
set argc 2
set __t0 [clock milliseconds]
set __rc [catch {source {%(gen)s}} __m]
if {$__rc && $__m ne "@@exit@@"} { __apunta error_tcl $__m; __apunta traza [string range $::errorInfo 0 1200] }
__apunta s_tcl [expr {([clock milliseconds] - $__t0) / 1000.0}]
set __bds {}
catch {set __bds [get_bd_designs -quiet]}
__apunta bds [llength $__bds]
if {[llength $__bds]} {
    # el diseño de arriba: el actual, si el script lo deja abierto; si no, el último creado (no los de dentro de
    # SmartConnect, que Vivado abre aparte)
    set __cur ""
    catch {set __cur [current_bd_design -quiet]}
    if {$__cur eq "" || [string match "bd_*" $__cur]} {
        foreach b $__bds { if {![string match "bd_*" [get_property NAME $b]]} { set __cur $b } }
        catch {current_bd_design $__cur}
    }
    __apunta diseno $__cur
    foreach c [get_bd_cells -quiet] { __apunta celda "[get_property NAME $c]|[get_property VLNV $c]" }
    set __v [catch {validate_bd_design -force} __mv]
    __apunta validado [expr {!$__v}]
    if {$__v} { __apunta error_valida $__mv }
    foreach sp [get_bd_addr_spaces -quiet -of_objects [get_bd_cells -quiet -hierarchical -filter {VLNV =~ "xilinx.com:ip:zynq_ultra_ps_e*"}]] {
        foreach s [get_bd_addr_segs -quiet -of_objects $sp] {
            __apunta direccion "[get_property PATH $s]|[get_property OFFSET $s]|[get_property RANGE $s]"
        }
    }
    catch { foreach s [get_bd_addr_segs -quiet -excluded] { __apunta excluido [get_property PATH $s] } }
}
__apunta fin 1
close $__f
__exit 0
"""
# ventanas de M_AXI_HPM0_FPD en el espacio del PS de la Zynq UltraScale+ (UG1085): 256 MB bajos y 4 GB altos
VENTANAS_HPM0 = [(0xA000_0000, 0xB000_0000), (0x4_0000_0000, 0x5_0000_0000)]


def juez_vivado(e: dict, codigo: str, modelo: str, semilla: int, k: int) -> dict:
    diseno = REPO / e["banco"]
    ref = _doc_ip(diseno)
    vlnv, nombre = ref.get("vlnv"), ref.get("nombre")
    ip_dir = CONSTR / "ipvivado" / diseno.name / "repo"
    ip_dir.mkdir(parents=True, exist_ok=True)
    if ref.get("compuesta"):    # 58b: la IP compuesta que empaquetó ip_vivado.py y, al lado, la de la DPU (DPU_IP)
        hecha = REPO / ".construccion" / "ip" / diseno.name / "repo"
        if not (hecha / "component.xml").is_file():
            return {"compila": False, "pasa": False, "tipo_fallo": None,
                    "error_juez": f"falta la IP compuesta empaquetada: herramientas/ip_vivado.py hdl/{diseno.name}"}
        for n, destino in [("compuesta", hecha)] + [(f"dpu{i}", Path(r)) for i, r in enumerate(DPU_IP.split(":"))]:
            if not (ip_dir / n).exists():
                (ip_dir / n).symlink_to(destino.resolve())
    trabajo = CONSTR / "vivado" / modelo / e["id"] / f"s{semilla}-k{k}"
    shutil.rmtree(trabajo, ignore_errors=True)
    (trabajo / "salida").mkdir(parents=True)
    (trabajo / "generado.tcl").write_text(codigo, encoding="utf-8")
    res = trabajo / "resultado.tsv"
    (trabajo / "juez.tcl").write_text(TCL_JUEZ % {"res": res, "ip_dir": ip_dir, "sal": trabajo / "salida",
                                                  "gen": trabajo / "generado.tcl",
                                                  "empaqueta": diseno / "ip" / "vivado" / "empaqueta.tcl"},
                                      encoding="utf-8")
    with Cerrojo() as c:
        p = X._ejecuta([VIVADO, "-mode", "batch", "-nojournal", "-log", "vivado.log", "-source", "juez.tcl"],
                       trabajo, 1800)
    it = {"espera_cerrojo_juez": c.espera, "vlnv": vlnv}
    r = collections.defaultdict(list)
    for ln in (res.read_text(encoding="utf-8", errors="replace").splitlines() if res.exists() else []):
        kk, _, v = ln.partition("\t")
        r[kk].append(v)
    log = (trabajo / "vivado.log").read_text(encoding="utf-8", errors="replace") if (trabajo / "vivado.log").exists() else ""
    errores_log = [l for l in log.splitlines() if l.startswith(("ERROR", "CRITICAL WARNING"))]
    # get_bd_pins con un nombre que no existe solo avisa, y conectar una lista vacía no es un error: se busca el aviso
    sin_objeto = [l for l in log.splitlines() if re.match(r"WARNING: \[BD 5-\d+\] No [\w ]*matched", l)]
    errores_log += sin_objeto
    it["errores_vivado"] = errores_log[:30]
    it["segundos_tcl"] = float(r["s_tcl"][0]) if r.get("s_tcl") else None
    if p.memoria_agotada:
        it.update(compila=False, pasa=False, tipo_fallo="memoria agotada al validar", errores=X.MEMORIA_AGOTADA)
        return it
    if r.get("error_empaqueta") or not r.get("empaquetada"):
        it.update(compila=False, pasa=False, tipo_fallo=None, error_juez=(r.get("error_empaqueta") or
                  [p.stderr[-800:] or "Vivado no arranca"])[0])
        return it
    celdas = [x.split("|") for x in r.get("celda", [])]
    propia = [n for n, v in celdas if v == vlnv]
    validado = r.get("validado") == ["1"]
    segs = [x.split("|") for x in r.get("direccion", [])]
    mios = [(pa, int(o, 16) if o.lower().startswith("0x") else int(o or 0), rg) for pa, o, rg in segs
            if propia and any(f"/{n}/" in pa or f"SEG_{n}_" in pa for n in propia)]
    error_tcl = " ".join(r.get("error_tcl", []))
    if re.search(r"'validate_bd_design' failed", error_tcl):   # el script acaba en validate_bd_design: no valida
        error_tcl = ""
    txt_err = error_tcl + "\n" + "\n".join(errores_log)
    it.update(celdas_ip=propia, validado=validado, direcciones_ip=[(pa, hex(o), rg) for pa, o, rg in mios],
              error_tcl=error_tcl[:800])
    tipo = None
    if error_tcl or not r.get("bds") or r["bds"] == ["0"]:
        if re.search(r"create_bd_cell|VLNV|IP definition|not found in the IP catalog|ip_repo", txt_err, re.I) and \
                not propia:
            tipo = "IP inexistente"
        elif re.search(r"get_bd_(intf_)?pins|get_bd_(intf_)?ports|[Pp]in .*(not found|does not exist)|"
                       r"No (interface )?pins|could not find|Cannot find|is not a valid|No objects found|"
                       r"invalid (pin|port)", txt_err, re.I):
            tipo = "puerto inexistente"
        else:
            tipo = "Tcl con error"
    elif not propia:
        tipo = "IP inexistente"
    elif sin_objeto:
        tipo = "puerto inexistente"
    elif not validado:
        tipo = "Tcl que no valida"
    elif not mios or not any(a <= o < b for o in [m[1] for m in mios] for a, b in VENTANAS_HPM0):
        tipo = "dirección fuera del rango"
    it["compila"] = not error_tcl
    it["pasa"] = tipo is None
    it["tipo_fallo"] = tipo
    partes = []
    if error_tcl:
        partes.append("El script se para con un error: " + error_tcl[:600])
    if r.get("error_valida"):
        partes.append("validate_bd_design falla: " + r["error_valida"][0][:600])
    if errores_log:
        partes.append("\n".join(errores_log[:12]))
    if tipo == "IP inexistente" and not error_tcl:
        partes.append(f"El diseño de bloques no tiene ninguna celda {vlnv}.")
    if tipo == "dirección fuera del rango":
        partes.append("La IP no tiene dirección asignada en la ventana de M_AXI_HPM0_FPD (0xA000_0000 a 0xAFFF_FFFF): "
                      + (", ".join(f"{pa} en {hex(o)}" for pa, o, _ in mios) or "sin segmento"))
    it["errores"] = "\n".join(partes)[-X.MAX_ERRORES:]
    return it


# ---------------------------------------------------------------- Vivado: el Tcl de un sistema de varias IP
TCL_JUEZ_SISTEMA = TCL_JUEZ.replace("    set __v [catch {validate_bd_design -force} __mv]", r"""    foreach n [get_bd_intf_nets -quiet] {
        set __e {}
        foreach p [get_bd_intf_pins -quiet -of_objects $n] { lappend __e [get_property PATH $p] }
        foreach p [get_bd_intf_ports -quiet -of_objects $n] { lappend __e "<puerto>" }
        __apunta red_intf [join $__e ","]
    }
    foreach n [get_bd_nets -quiet] {
        set __e {}
        foreach p [get_bd_pins -quiet -of_objects $n] { lappend __e [get_property PATH $p] }
        __apunta red [join $__e ","]
    }
    set __v [catch {validate_bd_design -force} __mv]""").replace(
    "set argv [list {%(ip_dir)s} {%(sal)s}]\nset argc 2", "set argv [list {%(ip_dir)s} {%(sal)s} %(extra)s]\nset argc [llength $argv]")


def requisitos_sistema(sdir: Path) -> dict:
    """Lo que debe tener el diseño de bloques de un sistema (sistemas/SN/sistema.yaml): las IP del libro por su VLNV,
    los flujos entre ellas (y con los adaptadores que el prompt pide: el axis_data_fifo de dos relojes de «cdc» y el
    módulo RTL de «rtl»), y sus interrupciones. Los adaptadores «campos» son para el DMA, que el prompt no pide."""
    import yaml
    y = yaml.safe_load((sdir / "sistema.yaml").read_text(encoding="utf-8"))
    tipo = {}
    for c in y["celdas"]:
        tipo[c["nombre"]] = _doc_ip(REPO / "hdl" / c["diseno"])["vlnv"]
    for a in y.get("adaptadores") or []:
        if a["tipo"] == "cdc":
            tipo[a["nombre"]] = "xilinx.com:ip:axis_data_fifo"
        elif a["tipo"] == "rtl":
            tipo[a["nombre"]] = f"module_ref:{a['modulo']}"
    flujos = []
    for a, b in y.get("conexiones") or []:
        ca, pa = a.split("/")
        cb, pb = b.split("/")
        if ca in tipo and cb in tipo:
            pa = pa.upper() if tipo[ca].endswith("axis_data_fifo") else pa
            pb = pb.upper() if tipo[cb].endswith("axis_data_fifo") else pb
            flujos.append(((tipo[ca], pa), (tipo[cb], pb)))
    irqs = []
    for c in y["celdas"]:
        d = _doc_ip(REPO / "hdl" / c["diseno"])
        irqs += [(tipo[c["nombre"]], i["nombre"]) for i in d.get("interrupciones") or []]
    extra = [str(sdir / a["fichero"]) for a in y.get("adaptadores") or [] if a["tipo"] == "rtl"]
    return {"vlnv": [tipo[c["nombre"]] for c in y["celdas"]], "tipo": tipo, "flujos": flujos, "irqs": irqs,
            "extra": extra}


def _coincide(vlnv_celda: str, buscado: str) -> bool:
    if buscado.startswith("module_ref:"):
        return vlnv_celda.split(":")[1:3] == ["module_ref", buscado.split(":", 1)[1]]
    if buscado.count(":") == 2:          # sin versión (las de AMD)
        return vlnv_celda.rsplit(":", 1)[0] == buscado
    return vlnv_celda == buscado


def juez_sistema(e: dict, codigo: str, modelo: str, semilla: int, k: int) -> dict:
    """El Tcl de un sistema en Vivado 2024.2 con las IP del libro ya empaquetadas: sin errores, con todas las IP, los
    flujos entre ellas, las interrupciones conectadas, validate_bd_design y cada IP en la ventana de M_AXI_HPM0_FPD."""
    sdir = REPO / e["banco"]
    req = requisitos_sistema(sdir)
    ip_dir = CONSTR / "ipsistema" / sdir.name
    ip_dir.mkdir(parents=True, exist_ok=True)
    import yaml
    for c in yaml.safe_load((sdir / "sistema.yaml").read_text(encoding="utf-8"))["celdas"]:
        hecha = REPO / ".construccion" / "ip" / c["diseno"] / "repo"
        if not (hecha / "component.xml").is_file():
            return {"compila": False, "pasa": False, "tipo_fallo": None,
                    "error_juez": f"falta la IP empaquetada: herramientas/ip_vivado.py hdl/{c['diseno']}"}
        if not (ip_dir / c["diseno"]).exists():
            (ip_dir / c["diseno"]).symlink_to(hecha.resolve())
    trabajo = CONSTR / "vivado" / modelo / e["id"] / f"s{semilla}-k{k}"
    shutil.rmtree(trabajo, ignore_errors=True)
    (trabajo / "salida").mkdir(parents=True)
    (trabajo / "generado.tcl").write_text(codigo, encoding="utf-8")
    res = trabajo / "resultado.tsv"
    (trabajo / "juez.tcl").write_text(TCL_JUEZ_SISTEMA % {
        "res": res, "ip_dir": ip_dir, "sal": trabajo / "salida", "gen": trabajo / "generado.tcl",
        "empaqueta": "/no/hace/falta", "extra": " ".join("{" + x + "}" for x in req["extra"])}, encoding="utf-8")
    with Cerrojo() as c:
        p = X._ejecuta([VIVADO, "-mode", "batch", "-nojournal", "-log", "vivado.log", "-source", "juez.tcl"],
                       trabajo, 1800)
    it = {"espera_cerrojo_juez": c.espera}
    r = collections.defaultdict(list)
    for ln in (res.read_text(encoding="utf-8", errors="replace").splitlines() if res.exists() else []):
        kk, _, v = ln.partition("\t")
        r[kk].append(v)
    log = (trabajo / "vivado.log").read_text(encoding="utf-8", errors="replace") if (trabajo / "vivado.log").exists() else ""
    errores_log = [l for l in log.splitlines() if l.startswith(("ERROR", "CRITICAL WARNING"))]
    sin_objeto = [l for l in log.splitlines() if re.match(r"WARNING: \[BD 5-\d+\] No [\w ]*matched", l)]
    errores_log += sin_objeto
    it["errores_vivado"] = errores_log[:30]
    if p.memoria_agotada:
        it.update(compila=False, pasa=False, tipo_fallo="memoria agotada al validar", errores=X.MEMORIA_AGOTADA)
        return it
    celdas = [x.split("|") for x in r.get("celda", [])]
    de_tipo = {b: [n for n, v in celdas if _coincide(v, b)] for b in set(req["tipo"].values())}
    faltan = [v for v in req["vlnv"] if not de_tipo.get(v)]
    redes_i = [x.split(",") for x in r.get("red_intf", [])]
    redes = [x.split(",") for x in r.get("red", [])]

    def unidas(a, b):
        ca, pa = a
        cb, pb = b
        pa_ = [f"/{n}/{pa}" for n in de_tipo.get(ca, [])]
        pb_ = [f"/{n}/{pb}" for n in de_tipo.get(cb, [])]
        return any(any(x in red for x in pa_) and any(x in red for x in pb_) for red in redes_i)
    sin_flujo = [f"{a[1]} → {b[1]}" for a, b in req["flujos"] if not unidas(a, b)]
    sin_irq = [f"{n}/{i}" for v, i in req["irqs"] for n in de_tipo.get(v, [])
               if not any(f"/{n}/{i}" in red and len(red) > 1 for red in redes)]
    validado = r.get("validado") == ["1"]
    segs = [x.split("|") for x in r.get("direccion", [])]
    mias = [n for v in req["vlnv"] for n in de_tipo.get(v, [])]
    fuera = []
    for n in mias:
        s_ = [(pa, int(o, 16) if o.lower().startswith("0x") else int(o or 0)) for pa, o, _ in segs
              if f"/{n}/" in pa or f"SEG_{n}_" in pa]
        if not s_ or not any(a <= o < b for _, o in s_ for a, b in VENTANAS_HPM0):
            fuera.append(n)
    error_tcl = " ".join(r.get("error_tcl", []))
    if re.search(r"'validate_bd_design' failed", error_tcl):
        error_tcl = ""
    txt_err = error_tcl + "\n" + "\n".join(errores_log)
    tipo = None
    if error_tcl or not r.get("bds") or r["bds"] == ["0"]:
        if faltan and re.search(r"create_bd_cell|VLNV|IP definition|not found in the IP catalog|ip_repo|module",
                                txt_err, re.I):
            tipo = "IP inexistente"
        elif re.search(r"get_bd_(intf_)?pins|get_bd_(intf_)?ports|[Pp]in .*(not found|does not exist)|"
                       r"No (interface )?pins|could not find|Cannot find|is not a valid|No objects found|"
                       r"invalid (pin|port)", txt_err, re.I):
            tipo = "puerto inexistente"
        else:
            tipo = "Tcl con error"
    elif faltan:
        tipo = "IP inexistente"
    elif sin_flujo:
        tipo = "flujo sin conectar"
    elif sin_objeto:
        tipo = "puerto inexistente"
    elif not validado:
        tipo = "Tcl que no valida"
    elif fuera:
        tipo = "dirección fuera del rango"
    elif sin_irq:
        tipo = "interrupción sin conectar"
    it.update(compila=not error_tcl, pasa=tipo is None, tipo_fallo=tipo, validado=validado, faltan=faltan,
              flujos_sin_conectar=sin_flujo, irq_sin_conectar=sin_irq, fuera_de_rango=fuera, error_tcl=error_tcl[:800])
    partes = []
    if error_tcl:
        partes.append("El script se para con un error: " + error_tcl[:600])
    if r.get("error_valida"):
        partes.append("validate_bd_design falla: " + r["error_valida"][0][:600])
    if errores_log:
        partes.append("\n".join(errores_log[:12]))
    if faltan and not error_tcl:
        partes.append("Faltan en el diseño de bloques las celdas: " + ", ".join(faltan))
    if sin_flujo and not error_tcl:
        partes.append("No hay conexión de interfaz (connect_bd_intf_net) para los flujos: " + ", ".join(sin_flujo))
    if fuera and not error_tcl:
        partes.append("Sin dirección en la ventana de M_AXI_HPM0_FPD (0xA000_0000 a 0xAFFF_FFFF): " + ", ".join(fuera))
    if sin_irq and not error_tcl:
        partes.append("Interrupciones sin conectar: " + ", ".join(sin_irq))
    it["errores"] = "\n".join(partes)[-X.MAX_ERRORES:]
    return it


# ---------------------------------------------------------------- gcc: el driver C contra la cabecera generada
_TIPOS_C = r"(?:int|void|bool|unsigned|float|double|size_t|ssize_t|u?int\d+_t|uintptr_t|char\s*\*|const\s+char\s*\*)"


def funciones_pedidas(prompt: str, cabecera: str) -> list[str]:
    """Las funciones con tipo que nombra el prompt y que no son de la cabecera generada."""
    nombres = re.findall(rf"\b{_TIPOS_C}\s+\**\s*(\w+)\s*\(", prompt)
    return [n for n in dict.fromkeys(nombres) if not re.search(rf"\b{re.escape(n)}\b", cabecera) and n != "main"]


def _macros(cab: str) -> dict[str, int]:
    out = {}
    for n, v in re.findall(r"#define\s+(\w+)\s+\(?\s*(0x[0-9A-Fa-f]+|\d+)[uUlL]*\s*\)?\s*$", cab, re.M):
        out[n] = int(v, 0)
    return out


def juez_gcc(e: dict, codigo: str, modelo: str, semilla: int, k: int) -> dict:
    diseno = REPO / e["banco"]
    ref = _doc_ip(diseno)
    nombre = ref.get("nombre", "")
    trabajo = CONSTR / "gcc" / modelo / e["id"] / f"s{semilla}-k{k}"
    shutil.rmtree(trabajo, ignore_errors=True)
    trabajo.mkdir(parents=True)
    cabeceras = [h for h in (diseno / "ip" / "sw").glob("*.h")] if (diseno / "ip" / "sw").exists() else []
    (trabajo / "sw").mkdir()                      # #include "sw/<n>.h" también vale: copias, no enlaces
    for h in cabeceras:
        shutil.copy2(h, trabajo / h.name)
        shutil.copy2(h, trabajo / "sw" / h.name)
    m = re.search(r"\b([\w-]+\.c)\b", e["prompt"])
    fuente = trabajo / (m.group(1) if m else f"{nombre}_driver.c")
    fuente.write_text(codigo, encoding="utf-8")
    flags = ["-std=c99", "-Wall", "-Werror"] + (["-Wextra"] if "-Wextra" in e["prompt"] else [])
    p = X._ejecuta(["gcc", *flags, "-c", fuente.name, "-o", "driver.o", "-I", ".", "-I", str(REPO)], trabajo, 120)
    salida = X._rutas(p.stderr + p.stdout)
    it = {"gcc": " ".join(["gcc", *flags, "-c"])}
    if p.memoria_agotada:
        it.update(compila=False, pasa=False, tipo_fallo="memoria agotada al compilar", errores=X.MEMORIA_AGOTADA)
        return it
    sin_coment = X._sin_comentarios(codigo)
    incluidas = re.findall(r'#\s*include\s*[<"]([^>"]+)[>"]', sin_coment)
    usa_cab = any(Path(i).name in {h.name for h in cabeceras} for i in incluidas)
    if p.returncode:
        nombres = re.findall(r"(?:implicit declaration of function|[‘'](\w+)[’'] undeclared|unknown type name)"
                             r"\s*[‘']?(\w*)", salida)
        malos = [a or b for a, b in nombres]
        ajenos = [n for n in malos if n and (n.lower().startswith(nombre.lower() + "_") or
                                             n.startswith(nombre.upper() + "_"))]
        tipo = "sin la cabecera" if not usa_cab else "nombre que no está en la cabecera" if ajenos else \
            "C que no compila"
        it.update(compila=False, pasa=False, tipo_fallo=tipo, errores=salida[-X.MAX_ERRORES:])
        return it
    it["compila"] = True
    problemas, tipo = [], None
    if not usa_cab:
        tipo = "sin la cabecera"
        problemas.append(f"No incluye la cabecera generada ({', '.join(h.name for h in cabeceras)}).")
    texto_cab = "\n".join(h.read_text(encoding="utf-8", errors="replace") for h in cabeceras)
    faltan = [f for f in funciones_pedidas(e["prompt"], texto_cab)
              if not re.search(rf"\b{re.escape(f)}\s*\([^;{{}}]*\)\s*\{{", sin_coment, re.S)]
    if faltan and not tipo:
        tipo = "función pedida que falta"
    if faltan:
        problemas.append("Faltan las funciones pedidas: " + ", ".join(faltan) + ".")
    macros = {}
    for h in cabeceras:
        macros.update(_macros(h.read_text(encoding="utf-8", errors="replace")))
    valores = {v for n, v in macros.items() if v > 1 and re.search(r"_(OFS|DESP|MSK|MASK|MASCARA)$", n)}
    a_mano = sorted({lit for lit in re.findall(r"\b0[xX][0-9A-Fa-f]+\b", sin_coment) if int(lit, 16) in valores}
                    | {lit for lit in re.findall(r"\bbase\w*\s*\+\s*(\d+|0[xX][0-9A-Fa-f]+)", sin_coment)
                       if int(lit, 0) in valores})
    it["a_mano"] = a_mano
    if a_mano and not tipo:
        tipo = "máscara o dirección a mano"
    if a_mano:
        problemas.append("Escribe a mano desplazamientos o máscaras que la cabecera ya define (" + ", ".join(a_mano)
                         + "): usa sus macros y funciones.")
    it["pasa"] = tipo is None
    it["tipo_fallo"] = tipo
    it["errores"] = " ".join(problemas)
    return it


# ---------------------------------------------------------------- 32-e10: la línea parametros del fpga.yaml
def juez_parametros(e: dict, codigo: str, modelo: str, semilla: int, k: int) -> dict:
    import yaml
    dir_t = CONSTR / "parametros" / modelo / e["id"] / f"s{semilla}-k{k}"
    shutil.rmtree(dir_t, ignore_errors=True)
    copia, cfg, _ = X.prepara(e, dir_t / "repo", None, "verilog")
    try:
        d = yaml.safe_load(codigo)
        pars = d.get("parametros", d) if isinstance(d, dict) else None
        assert isinstance(pars, dict) and pars, "no hay un diccionario parametros"
        pars = {str(a): int(b) for a, b in pars.items()}
    except Exception as x:   # noqa: BLE001 - lo que escriba el modelo
        return {"compila": False, "pasa": False, "tipo_fallo": "sintaxis", "errores": f"El YAML no se lee: {x}"}
    cfg["parametros"] = pars
    for t in (cfg.get("parametros_prueba") or {}):
        cfg["parametros_prueba"][t] = dict(pars)
    (copia / "fpga.yaml").write_text(yaml.safe_dump(cfg, allow_unicode=True, sort_keys=False), encoding="utf-8")
    sim = X.simula(copia, dir_t / "c", 600)
    ok = X.pasa(sim)
    return {"compila": True, "pasa": ok, "tipo_fallo": None if ok else
            ("memoria agotada al simular" if sim["memoria_agotada"] else "otro"),
            "simulacion": sim.get("simulacion", {}),
            "errores": "" if ok else (X.extracto_sim(sim["log"]) or sim.get("error", "el banco falla"))}


# tiempo máximo del banco de un ejercicio. Hasta el 2026-12-25 05:30 (toda la semilla 1 y el principio de la 2) era
# max(240 s, 8 × el banco de la solución), como en el cap. 18; un diseño generado que no termina llegaba a 50 min.
# Desde entonces, 10 × el banco medido de la solución, entre 120 y 600 s (600 s si no hay medida). De la semilla 1,
# 11 intentos pasaron de ese tope nuevo y ninguno de ellos pasó el banco.
CAMBIOS = [{"fecha": "2026-12-25 05:30", "que": "tiempo máximo del banco de los ejercicios",
            "antes": "max(240 s, 8 × banco de la solución) (hasta 2984 s en 40-e10-ultrasonidos)",
            "ahora": "min(600 s, max(120 s, 10 × banco de la solución)); 600 s sin medida",
            "semilla_1": "toda con el tope anterior; 11 intentos lo superaron y ninguno pasó",
            "desde": "semilla 2 de qwen2.5-7b desde 40-e10-ultrasonidos (intento 2 aún con el anterior)"},
           {"fecha": "2026-12-25 05:45", "que": "el mismo tope, con un mínimo de 2 × el banco de la solución",
            "ahora": "max(min(600 s, max(120 s, 10 × solución)), 2 × solución): 746 s en 40-e10-ultrasonidos; "
                     "los demás ejercicios no cambian"}]


def tiempo_banco(t_solucion: float | None) -> int:
    if t_solucion is None:
        return 600
    return int(max(min(600, max(120, 10 * t_solucion)), 2 * t_solucion))   # nunca menos que 2 × la solución


# ---------------------------------------------------------------- una ejecución (modelo, prompt, semilla)
def ejecuta(e: dict, modelo: str, semilla: int) -> dict:
    juez = juez_de(e)
    if juez == "banco":
        t = REPO / "evidencia" / f"{e['banco'].split('/')[-1]}.json"
        t_orig = sum(v.get("segundos", 5) for v in json.loads(t.read_text())["simulacion"].values()) \
            if t.exists() else 60
        reg = X.ejecuta(e, modelo, semilla, tiempo_banco(t_orig if t.exists() else None))
        reg.update(tipo=e["tipo"], juez="banco")
        for it in reg["intentos"]:
            it["segundos_juez"] = it.get("segundos_banco")
        (GENERADO / modelo / e["id"] / f"semilla-{semilla}" / "registro.json").write_text(
            json.dumps(reg, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        return reg
    salida = SALIDA[juez]
    base = GENERADO / modelo / e["id"] / f"semilla-{semilla}"
    shutil.rmtree(base, ignore_errors=True)
    base.mkdir(parents=True)
    mensajes = [{"role": "system", "content": SISTEMA[salida]}, {"role": "user", "content": mensaje_inicial(e)}]
    reg = {"id": e["id"], "capitulo": e["capitulo"], "tipo": e["tipo"], "juez": juez, "modelo": modelo,
           "modelo_ollama": X.MODELOS[modelo], "semilla": semilla, "opciones": X.OPCIONES, "lenguaje": salida,
           "adjuntos": [n for n, _ in adjuntos(e)], "intentos": [], "fin": False}
    extension = {"yaml": "ip.yaml", "hls_ip": "ip.yaml", "verilog": "envoltorio.v", "tcl": "generado.tcl",
                 "c": "generado.c", "parametros": "parametros.yaml"}[salida]
    for k in range(1, INTENTOS + 1):
        r = pide(modelo, mensajes, semilla)
        codigo = extrae(r["texto"], salida)
        cpp = extrae_cpp(r["texto"]) if salida == "hls_ip" else ""
        dir_k = base / f"intento-{k}"
        dir_k.mkdir()
        (dir_k / "respuesta.txt").write_text(r["texto"], encoding="utf-8")
        (dir_k / extension).write_text(codigo, encoding="utf-8")
        t0 = time.time()
        it = {"intento": k, "segundos_generacion": r["segundos"], "tokens": r["tokens"],
              "tokens_prompt": r["tokens_prompt"], "espera_cerrojo": r.get("espera_cerrojo", 0),
              "lineas": codigo.count("\n") + 1}
        if juez == "ip-compuesta":
            it.update(juez_compuesta(e, codigo, modelo, semilla, k))
        elif juez.startswith("ip-"):
            it.update(juez_ip(e, codigo, cpp, modelo, semilla, k, juez))
        elif juez == "vivado":
            it.update(juez_vivado(e, codigo, modelo, semilla, k))
        elif juez == "sistema":
            it.update(juez_sistema(e, codigo, modelo, semilla, k))
        elif juez == "gcc":
            it.update(juez_gcc(e, codigo, modelo, semilla, k))
        else:
            it.update(juez_parametros(e, codigo, modelo, semilla, k))
        it["segundos_juez"] = round(time.time() - t0, 1)
        if it.get("error_juez"):
            raise RuntimeError(f"el juez no ha podido juzgar: {it['error_juez']}")
        (dir_k / "resultado.json").write_text(json.dumps(it, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        reg["intentos"].append(it)
        print(f"  {modelo} {e['id']} s{semilla} intento {k}: {'PASA' if it['pasa'] else it['tipo_fallo']} "
              f"({r['segundos']} s + {it['segundos_juez']} s)", flush=True)
        if it["pasa"]:
            break
        mensajes += [{"role": "assistant", "content": r["texto"]},
                     {"role": "user", "content": "No pasa el juez. Esto dice:\n```\n" +
                      ((it.get("errores") or "").strip() or "(sin mensaje)") +
                      "\n```\nCorrígelo y devuélvelo completo en un solo bloque."}]
    for d in (CONSTR / "ip" / modelo / e["id"], CONSTR / "gcc" / modelo / e["id"],
              CONSTR / "parametros" / modelo / e["id"]):
        shutil.rmtree(d, ignore_errors=True)
    for d in (CONSTR / "vivado" / modelo / e["id"]).glob("*/salida"):
        shutil.rmtree(d, ignore_errors=True)      # el proyecto de Vivado; quedan el log y el resultado
    reg["fin"] = True
    (base / "registro.json").write_text(json.dumps(reg, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return reg


# ---------------------------------------------------------------- resumen y evidencias
def _registros() -> list[dict]:
    out = []
    for f in sorted(GENERADO.glob("*/*/semilla-*/registro.json")):
        r = json.loads(f.read_text(encoding="utf-8"))
        if r.get("fin"):
            r["_mtime"] = f.stat().st_mtime
            out.append(r)
    return out


def texto_fallos(ejec: list[dict], n_modelos: int) -> str:
    n = len(ejec)
    pasan = sum(1 for x in ejec if x["intento_pasa"])
    semillas = sorted({x["semilla"] for x in ejec})
    if semillas == [1, 2, 3] and n == n_modelos * 3:
        cab = f"En {n} ejecuciones ({n_modelos} modelos × 3 semillas)"
    elif semillas == [1]:
        cab = f"En {n} ejecuciones ({n_modelos} modelos, semilla 1 de 3)"
    else:
        cab = f"En {n} ejecuciones ({n_modelos} modelos, semillas {', '.join(map(str, semillas))} de 3)"
    cab += ", no pasó ninguna." if not pasan else ", pasó 1." if pasan == 1 else f", pasaron {pasan}."
    tipos = collections.Counter(t for x in ejec for t in x["tipos"] if t)
    if not tipos:
        return cab + " Ningún intento falló."
    lista = ", ".join(f"{t} ({c})" for t, c in tipos.most_common(3))
    return cab + f" Fallos más frecuentes: {lista}."


def resumen() -> dict:
    regs = _registros()
    todos = {p["id"]: p for p in prompts()}
    ejec = []
    for r in regs:
        if r["id"] not in todos:
            continue
        its = r["intentos"]
        k_pasa = next((i["intento"] for i in its if i["pasa"]), None)
        ejec.append({"id": r["id"], "capitulo": r["capitulo"], "tipo": r.get("tipo", todos[r["id"]]["tipo"]),
                     "juez": r.get("juez", juez_de(todos[r["id"]])), "modelo": r["modelo"], "semilla": r["semilla"],
                     "lenguaje": r["lenguaje"], "intento_pasa": k_pasa, "n_intentos": len(its),
                     "compila_1": its[0].get("compila"), "tipo_1": its[0].get("tipo_fallo"),
                     "tipo_final": its[-1].get("tipo_fallo"), "tipos": [i.get("tipo_fallo") for i in its],
                     "seg_gen": [i["segundos_generacion"] for i in its],
                     "seg_juez": [i.get("segundos_juez") or i.get("segundos_banco") or 0 for i in its],
                     "espera_cerrojo": [i.get("espera_cerrojo", 0) for i in its],
                     "tokens": [i["tokens"] for i in its], "lineas": [i["lineas"] for i in its],
                     "ip_py_fecha": sorted({i["ip_py_fecha"] for i in its if i.get("ip_py_fecha")}),
                     "fin": time.strftime("%Y-%m-%d %H:%M", time.localtime(r["_mtime"]))})
    modelos = list(X.MODELOS)
    tabla = {}
    for t in TIPOS_NUEVOS:
        tabla[t] = {}
        for m in modelos:
            xs = [x for x in ejec if x["tipo"] == t and x["modelo"] == m]
            tabla[t][m] = {"ejecuciones": len(xs), "pasan": sum(1 for x in xs if x["intento_pasa"]),
                           "pasan_al_primero": sum(1 for x in xs if x["intento_pasa"] == 1)}
    mt = [r["_mtime"] for r in regs]
    horas_gen = sum(sum(x["seg_gen"]) for x in ejec) / 3600
    horas_juez = sum(sum(x["seg_juez"]) for x in ejec) / 3600
    horas_espera = sum(sum(x["espera_cerrojo"]) for x in ejec) / 3600
    res = {"descripcion": "Experimento del Libro-024 (2026-12-24): prompts de IP, integración y ejercicios, generados "
                          "por modelos locales y juzgados por ip.py --banco, Vivado, gcc o el banco de la solución",
           "orden": "~/.venvs/fpga/bin/python ia/experimento24.py", "modelos": X.MODELOS, "opciones": X.OPCIONES,
           "semillas": X.SEMILLAS, "intentos_max": INTENTOS, "fecha": time.strftime("%Y-%m-%d %H:%M"),
           "prompts": [p["id"] for p in todos.values()],
           "no_juzgables": NO_JUZGABLES, "juzgados_en_parte": PARCIALES,
           "ip_py_fechas": sorted({f for x in ejec for f in x["ip_py_fecha"]}),
           "nota_ip_py": "Si ip.py cambió durante el experimento (envoltorio Avalon y entrada «pide»), los jueces ip "
                         "medidos antes siguen valiendo para la parte AXI; cada ejecución lleva la fecha de ip.py.",
           "tipos_ip": TIPOS_IP, "tipos_integracion": TIPOS_INTEGRACION, "tipos_sistema": TIPOS_SISTEMA,
           "tipos_ejercicio": X.TIPOS,
           "pasan_por_tipo": tabla, "cambios": CAMBIOS,
           "horas": {"generacion": round(horas_gen, 2), "jueces": round(horas_juez, 2),
                     "espera_cerrojo": round(horas_espera, 2),
                     "reloj": round((max(mt) - min(mt)) / 3600, 2) if mt else 0,
                     "primera": time.strftime("%Y-%m-%d %H:%M", time.localtime(min(mt))) if mt else None,
                     "ultima": time.strftime("%Y-%m-%d %H:%M", time.localtime(max(mt))) if mt else None},
           "ejecuciones": ejec}
    EV_EXP.write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    # ia24-prompts.json: lo que lee calculos/ia24.py; se lee antes y se conservan las claves que no son de aquí
    previo = json.loads(EV_PROMPTS.read_text(encoding="utf-8")) if EV_PROMPTS.exists() else {}
    por_id = collections.defaultdict(list)
    for x in ejec:
        por_id[x["id"]].append(x)
    for i, p in todos.items():
        if i in NO_JUZGABLES:
            previo[i] = {**previo.get(i, {}), "fallos": f"No se juzga automáticamente: {NO_JUZGABLES[i]}.",
                         "pasa": "sin juzgar", "juzgable": False, "tipo": p["tipo"]}
            continue
        xs = por_id.get(i)
        if not xs:
            continue
        pm = {m: f"{sum(1 for x in xs if x['modelo'] == m and x['intento_pasa'])} de "
                 f"{sum(1 for x in xs if x['modelo'] == m)}" for m in modelos}
        previo[i] = {**previo.get(i, {}), "fallos": texto_fallos(xs, len(modelos)),
                     "pasa": f"{sum(1 for x in xs if x['intento_pasa'])} de {len(xs)}", "pasa_por_modelo": pm,
                     "tipos": dict(collections.Counter(t for x in xs for t in x["tipos"] if t).most_common()),
                     "semillas": sorted({x["semilla"] for x in xs}), "tipo": p["tipo"], "juez": juez_de(p),
                     **({"juzgado_en_parte": PARCIALES[i]} if i in PARCIALES else {})}
    EV_PROMPTS.write_text(json.dumps(previo, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return res


def texto_resumen(res: dict, semilla: int | None = None) -> str:
    xs = [x for x in res["ejecuciones"] if semilla is None or x["semilla"] == semilla]
    lineas = [f"Experimento ia24 ({'semilla ' + str(semilla) if semilla else 'todas las semillas'}): "
              f"{len(xs)} ejecuciones, {res['fecha']}."]
    for t in TIPOS_NUEVOS:
        partes = []
        for m in X.MODELOS:
            ys = [x for x in xs if x["tipo"] == t and x["modelo"] == m]
            partes.append(f"{m} {sum(1 for x in ys if x['intento_pasa'])} de {len(ys)}")
        lineas.append(f"  {t}: " + "; ".join(partes))
    c = collections.Counter(tt for x in xs for tt in x["tipos"] if tt)
    lineas.append("  fallos más frecuentes: " + ", ".join(f"{a} ({b})" for a, b in c.most_common(8)))
    h = res["horas"]
    lineas.append(f"  horas: reloj {h['reloj']}, generación {h['generacion']}, jueces {h['jueces']}, "
                  f"espera del cerrojo {h['espera_cerrojo']}")
    lineas.append(f"  sin juzgar: {', '.join(NO_JUZGABLES)}")
    return "\n".join(lineas)


def hecho(modelo: str, i: str, s: int) -> bool:
    f = GENERADO / modelo / i / f"semilla-{s}" / "registro.json"
    return f.exists() and json.loads(f.read_text(encoding="utf-8")).get("fin", False)


def main(argv: list[str]) -> int:
    if "--resumen" in argv:
        print(texto_resumen(resumen()))
        return 0
    _engancha_experimento()
    X.comprueba_tope()

    def opcion(nombre, defecto):
        return argv[argv.index(nombre) + 1].split(",") if nombre in argv else defecto
    modelos = opcion("--modelos", list(X.MODELOS))
    semillas = [int(s) for s in opcion("--semillas", [str(s) for s in X.SEMILLAS])]
    ids = opcion("--ids", None)
    tipos = opcion("--tipos", list(TIPOS_NUEVOS))
    antes = opcion("--antes", [])
    lista = [p for p in prompts() if (ids is None or p["id"] in ids) and p["tipo"] in tipos]
    lista.sort(key=lambda p: p["id"] not in antes)      # estable: los de --antes primero, el resto en su orden
    CONSTR.mkdir(parents=True, exist_ok=True)
    fuentes = [Path(__file__).resolve(), Path(X.__file__).resolve()]
    fechas = [f.stat().st_mtime for f in fuentes]
    # cada semilla: los dos modelos, y una segunda pasada por lo que haya dado error del experimento (no del modelo)
    for s, pasada, m in ((s, pasada, m) for s in semillas for pasada in (1, 2) for m in modelos):
        for e in lista:
            if e["id"] in NO_JUZGABLES or hecho(m, e["id"], s):
                continue
            if [f.stat().st_mtime for f in fuentes] != fechas:   # arnés corregido: sigue con el código nuevo
                print("  el arnés ha cambiado: se vuelve a cargar", flush=True)
                os.execv(sys.executable, [sys.executable, *sys.argv])
            try:
                ejecuta(e, m, s)
            except Exception as x:   # noqa: BLE001 - un fallo de una ejecución no para el experimento
                import traceback
                msg = f"{time.strftime('%Y-%m-%d %H:%M')} {m} {e['id']} s{s}: {type(x).__name__}: {x}"
                print("  ERROR DEL EXPERIMENTO " + msg, flush=True)
                with open(REGISTRO_ERRORES, "a", encoding="utf-8") as f:
                    f.write(msg + "\n" + traceback.format_exc() + "\n")
            resumen()
        res = resumen()
        if s == 1 and pasada == 2 and m == modelos[-1] and ids is None and set(tipos) == set(TIPOS_NUEVOS) \
                and not AVISO_SEMILLA1.exists():
            faltan = [f"{mm} {p['id']}" for mm in X.MODELOS for p in prompts()
                      if p["id"] not in NO_JUZGABLES and not hecho(mm, p["id"], 1)]
            AVISO_SEMILLA1.write_text(texto_resumen(res, 1) + "\n" + (f"  sin terminar: {', '.join(faltan)}\n"
                                                                    if faltan else ""), encoding="utf-8")
            print(f"aviso: {AVISO_SEMILLA1}", flush=True)
    print(texto_resumen(resumen()))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
