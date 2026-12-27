"""herramientas/ip.py: de hdl/NNx-nombre/ip.yaml, la IP del diseño con sus buses, sin tocar su RTL.

Generaliza hdl/21a-pwm-axil/genera.py: allí el mapa de registros (registros.yaml) daba el esclavo AXI4-Lite, la
cabecera C, el HTML, el IP-XACT y el Tcl de Vivado; aquí un solo ip.yaml por diseño da, en hdl/NNx-nombre/ip/:

  rtl/<n>_ip.v          registros, adaptadores de flujo e interrupción alrededor del núcleo (bus interno sencillo)
  rtl/<n>_fifo.v        FIFO de salida, si algún flujo de salida del núcleo no admite contrapresión
  rtl/<n>_axi.v         AXI4-Lite (control y estado) + AXI4-Stream (datos), con atributos X_INTERFACE_* para Vivado
  rtl/<n>_avalon.v      Avalon-MM + Avalon-ST, para Platform Designer (Quartus)
  rtl/<n>_wb.v          Wishbone B4 clásico + flujos valid/ready/first/last al estilo de LiteX
  sw/<n>.h, sw/<n>.c    driver C: desplazamientos, posiciones y máscaras, y funciones de acceso
  ipxact/<n>_axi.xml    IEEE 1685-2014: interfaces AXI, puertos, parámetros y mapa de registros
  vivado/empaqueta.tcl  empaquetado con ipx:: (y vivado/kv260_bd.tcl, el diseño de bloques de prueba de la KV260)
  quartus/<n>_avalon_hw.tcl   componente de Platform Designer
  litex/<n>_litex.py    clase de LiteX (Migen) con el bus Wishbone y los flujos como stream.Endpoint
  doc/ip.json           interfaces y mapa, para el maquetador (:::ip) y para el símbolo (herramientas/ip_simbolo.py)
  doc/registros.html    la tabla del mapa

Uso (desde repo/, con ~/.venvs/fpga/bin/python):
  python herramientas/ip.py hdl/26a-fir              genera
  python herramientas/ip.py hdl/26a-fir --compara    dice si algo generado no coincide con el ip.yaml (sale 1)
  python herramientas/ip.py hdl/26a-fir --banco      genera y pasa el banco cocotb de la IP por los tres buses;
                                                     deja evidencia/26a-fir-ip-banco.json
  python herramientas/ip.py --todos [--banco]        todos los hdl/*/ip.yaml
Todo lo que ejecuta código (yosys y GHDL para leer los puertos del núcleo, Icarus y cocotb para el banco) corre en
un scope de systemd con 8 GB y sin swap; si el tope no se aplica, no se ejecuta nada.

---------------------------------------------------------------- el formato de ip.yaml
nombre: fir                    # prefijo de módulos y ficheros (fir_axi, fir_avalon, fir_wb); minúsculas
titulo: FIR de 41 tomas        # lo que ve el usuario en el catálogo
version: "1.0"                 # mayor.menor: va en el registro ID y en la VLNV libro-fpga:libro:<n>_axi:<version>
modelo: modelo.py              # opcional: el modelo de referencia (por defecto, modelo.py de la carpeta)
nucleo:
  modulo: fir_ts               # módulo o entidad del núcleo
  ficheros: [rtl/fir_ts.v]     # desde la carpeta del diseño; .vhd/.vhdl → VHDL-2008
  datos: [rtl/fir_coef.hex]    # opcional: ficheros que lee el núcleo ($readmemh, textio)
  reloj: clk
  reset: rst                   # o {puerto: rst_n, activo: bajo}; síncrono. Por defecto activo alto
  habilita: CTRL.EN            # opcional: el núcleo está en reset mientras ese campo valga 0
  fijos: {puerto: 0}           # opcional: entradas del núcleo atadas a una constante
parametros:                    # los que recibe el núcleo; todos van al Verilog como parámetros de <n>_ip
  N:     {valor: 41, descripcion: tomas}
  F_CLK: {valor: 100000000, expone: true}   # expone: parámetro de la IP (solo si no cambia anchos de puertos)
registros:                     # el ID (0x00) lo pone el generador: 0xNNL0MMmm (21a, 1.0 → 0x21A00100)
  - nombre: CTRL
    desp: 0x04                 # opcional: si falta, el siguiente libre
    descripcion: Control
    campos:                    # bits opcional: si falta, el siguiente libre con el ancho del puerto (o «ancho»)
      - {nombre: EN, bits: "0", acceso: rw, reset: 0, puerto: en, descripcion: ...}
  - {nombre: CUENTA, acceso: ro, puerto: cuenta, descripcion: ...}   # sin campos: un campo VALOR
  # acceso y ligadura de cada campo:
  #   rw     puerto: entrada del núcleo que gobierna (o ninguno: lo usa la IP, como «habilita»)
  #   ro     puerto: salida del núcleo, o @<flujo>.ocupacion (palabras en el FIFO de salida)
  #   w1c    pone: salida del núcleo que lo pone a 1 (un ciclo), o @<flujo>.desborde; escribir 1 lo borra
  #   pulso  puerto: entrada del núcleo que recibe un ciclo a 1 al escribir 1; se lee 0
  #   const  valor: número o expresión de parámetros («1 << AW»)
flujos:
  entrada:                     # AXI4-Stream esclavo s_axis_<nombre>
    - nombre: x
      datos: x                 # puerto del núcleo (tdata; se rellena a múltiplo de 8 bits)
      valido: x_val            # entrada del núcleo; vale tvalid & tready
      listo: "~llena"          # salida del núcleo que es tready («~» la niega); sin listo, el núcleo no frena
      ultimo: ...              # opcional: tlast;  usuario: ... opcional: tuser
      signo: true              # opcional: tdata es un entero con signo (el banco lo lee así)
  salida:                      # AXI4-Stream maestro m_axis_<nombre>
    - nombre: y
      datos: y
      valido: y_val            # salida del núcleo
      listo: ...               # entrada del núcleo que recibe tready; sin listo, la IP pone un FIFO de «fifo» palabras
      pide: lee                # o: el núcleo entrega cuando se le pide (una FIFO), «latencia» ciclos después
      latencia: 1
      fifo: 16                 # potencia de 2 (por defecto 16)
      credito: x               # una salida por cada entrada de x: x se frena para que el FIFO no desborde
interrupciones:                # nivel alto: OR de (fuente AND habilita)
  - {nombre: irq, fuente: [ESTADO.FIN], habilita: CTRL.IRQ_EN}
conduits:                      # puertos del núcleo que salen de la IP tal cual (patillas, señales de E/S)
  - {nombre: pwm_o, puerto: pwm_o, descripcion: ..., reposo: 1}   # reposo: valor de una entrada en el banco
prueba:                        # lo que hace el banco por el bus (herramientas/ip_banco.py), además de los registros
  parametros: {F_CLK: 2000000}   # sustituyen a los de la IP en el banco (simulación más corta)
  bucle: {rxd: txd}              # conduits unidos en el banco (entrada: salida)
  flujo:                         # estímulos por los flujos y referencia del modelo; expresiones de Python con
    - nombre: impulso            # modelo, azar(n, lo, hi, semilla), random, math y los parámetros; las entradas
      programa: {CTRL.EN: 1}     # ya enviadas se llaman como su flujo (x). Un texto de varias líneas se ejecuta
      entradas: {x: "[32767] + [0]*45"}          # y deja el resultado en «resultado»
      salidas: {y: "modelo.fir(x)"}
  conduit:                       # salidas de conduit ciclo a ciclo desde que «arranque» se pone a 1
    - {nombre: onda, programa: {PER: 10}, arranque: CTRL.EN, ciclos: 200, salidas: "<dict puerto: lista>"}
  interrupcion:                  # habilita a 0: provoca, la fuente sube y irq no; habilita a 1: irq sube;
    - {nombre: irq, provoca: {registros: {CTRL.EN: 1}, flujo: {tx: [90]}}, ciclos: 300, para: {CTRL.EN: 0}}
---------------------------------------------------------------- extensiones (2026-12-24)
relojes:                       # 1) dominios de reloj además del del bus (aclk): cada uno con su reloj y su reset
  - {nombre: wclk, puerto: wclk, reset: wrst, mhz: 150}    # reset: {puerto, activo: alto|bajo}; mhz: pl_clkN en la KV260
nucleo.reloj: null             #    si el núcleo no tiene el reloj del bus; flujos y campos llevan «reloj: wclk»
                               #    (el flujo va en ese dominio; un ro o rw con puerto se sincroniza con 2 biestables)
flujos.salida[].relacion: "16:1"   # 2) crédito M:N (entradas:salidas): diezmadores 16:1, interpoladores 1:4
flujos.salida[].ultimo: "@cada 4"  #    tlast generado cada K palabras (K: número o parámetro expuesto, «@cada N»)
nativo: {bus: avalon, prefijo: avs_, latencia_lectura: 1, error: false, fuera_lee_cero: true}
                               # 3) paso directo: el núcleo ya es esclavo axi4lite|avalon|wishbone (prefijo + sufijos
                               #    estándar; mayusculas: true para AWADDR…). Su envoltorio es el núcleo; los otros dos
                               #    llevan un puente (rtl/<n>_puente.v). registros: el mapa del núcleo, sin puerto.
                               #    interrupciones: [{nombre: irq, puerto: <salida del núcleo>}]
compuesta:                     # 4) jerarquía: IP de otros diseños en un diseño de bloques, empaquetado como una IP
  celdas: [{nombre: fir, diseno: 26a-fir}, {nombre: cic, diseno: 29a-cic}]   # (ip_vivado.py; aquí no se genera nada)
  conexiones: [[fir/m_axis_y, cic/s_axis_x]]   # lo que no se une sale como <celda>_<flujo>; s_axi, por SmartConnect
hls:                           # 5) Vitis HLS: «ip.py hdl/NNx --hls» sintetiza y exporta (export_design ip_catalog)
  fuentes: [hls/fir.cpp]       #    una top <nombre>_hls que llama a «funcion» con s_axi_control (ap_ctrl_hs);
  incluye: [hls/fir.h]         #    núcleo, bus nativo, flujos, irq y mapa salen de lo que escribe Vitis HLS
  funcion: fir
  argumentos: [{nombre: x, tipo: "hls::stream<dato_t> &", interfaz: axis, sentido: entrada, signo: true}]
nucleo.anchos: {sal_k: "$clog2(N)"}   # 6) anchos que cambian con un parámetro expuesto (se comprueban con el
flujos[].datos: [sal_re, sal_im]      #    valor por defecto); datos y usuario pueden juntar varios puertos (el
flujos[].usuario: sal_k               #    primero, en los bits bajos); prueba.parametros cambia los expuestos
prueba.secuencia:              # escrituras y lecturas por el bus contra el modelo (útil con bus nativo)
  - {nombre: div, pasos: [{escribe: {DIVIDENDO: 1000}}, {espera: 10}, {lee: {COCIENTE: "1000 // 7"}}]}
prueba.flujo[].salidas: palabras o (dato, tuser, tlast); prueba.interrupcion[].borra: escrituras que la bajan
Nombres que ve el banco dentro de la IP (instancia «ip» de cada envoltorio): c_<reg>_<campo> (en minúsculas) para
cada campo, rst_nucleo y n_<puerto> para cada puerto del núcleo.
"""
from __future__ import annotations

import itertools
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parents[1]
BIN = Path(sys.executable).parent
CONSTRUCCION = REPO / ".construccion" / "ip"
EVIDENCIA = Path(os.environ.get("IP_EVIDENCIA", REPO / "evidencia"))   # otra carpeta solo para pruebas del generador
VENDOR, LIBRERIA = "libro-fpga", "libro"
ACCESOS = {"rw", "ro", "w1c", "const", "pulso"}
GEN = "GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano."
VARIANTES = ("axi", "avalon", "wb")


class ErrorIP(ValueError):
    pass


# ---------------------------------------------------------------- tope de memoria (como ia/experimento.py)
MEMORIA_MAX = "8G"
_MARCA = "@@memoria-agotada@@"
_ENVOLTORIO = ('"$@"; rc=$?; f=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup)/memory.events; '
               f'grep -qs "^oom_kill [1-9]" "$f" && echo {_MARCA} >&2; exit $rc')
_unidades = itertools.count()
_tope_ok = False


def _con_tope(orden):
    unidad = f"ip-{os.getpid()}-{next(_unidades)}"
    return unidad, ["systemd-run", "--user", "--scope", "--quiet", f"--unit={unidad}", "-p", f"MemoryMax={MEMORIA_MAX}",
                    "-p", "MemorySwapMax=0", "--", "sh", "-c", _ENVOLTORIO, "sh", *map(str, orden)]


def comprueba_tope():
    """Sin tope no se ejecuta nada: lee memory.max y memory.swap.max desde dentro de un scope."""
    global _tope_ok
    if _tope_ok:
        return
    _, orden = _con_tope(["sh", "-c", "d=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); "
                                      "cat $d/memory.max $d/memory.swap.max"])
    p = subprocess.run(orden, capture_output=True, text=True, timeout=60)
    if p.returncode or p.stdout.split() != [str(8 << 30), "0"]:
        raise RuntimeError(f"el tope de memoria no se aplica (systemd-run --user): {p.stdout!r} {p.stderr!r}")
    _tope_ok = True


def espera_memoria(minimo_gb=20):
    avisado = False
    while True:
        with open("/proc/meminfo") as f:
            d = next(int(l.split()[1]) for l in f if l.startswith("MemAvailable")) / 2**20
        if d >= minimo_gb:
            return
        if not avisado:
            print(f"  esperando memoria: {d:.0f} GB disponibles, hacen falta {minimo_gb}", flush=True)
            avisado = True
        time.sleep(30)


def ejecuta(orden, cwd, tiempo=900, entorno=None):
    """Ejecuta con tope (todo el árbol de procesos) y tiempo. memoria_agotada: el núcleo mató algo por memoria."""
    comprueba_tope()
    espera_memoria()
    env = dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}", **(entorno or {}))
    unidad, envuelta = _con_tope(orden)
    with tempfile.TemporaryFile() as out, tempfile.TemporaryFile() as err:
        try:
            rc = subprocess.run(envuelta, cwd=cwd, stdout=out, stderr=err, timeout=tiempo, env=env).returncode
        except subprocess.TimeoutExpired:
            rc = 124
        finally:
            subprocess.run(["systemctl", "--user", "kill", "--signal=KILL", f"{unidad}.scope"], capture_output=True)
        out.seek(0)
        err.seek(0)
        so = out.read()[-(4 << 20):].decode(errors="replace")
        se = err.read()[-(4 << 20):].decode(errors="replace")
    p = subprocess.CompletedProcess(orden, rc, so, se.replace(_MARCA + "\n", ""))
    p.memoria_agotada = _MARCA in se or rc == -9
    return p


# ---------------------------------------------------------------- lectura y normalización
def clave_de(diseno: Path) -> str:
    m = re.match(r"(\d\d)([a-z])-", diseno.name)
    if not m:
        raise ErrorIP(f"{diseno.name}: el nombre no es NNx-nombre")
    return m.group(1) + m.group(2)


def identificador(clave: str, version: str) -> int:
    """0xNNL0MMmm: el número del capítulo en BCD, la letra en hexadecimal, y la versión mayor.menor.
    De la g a la z (2026-12-27, 33g), el byte de la letra es su orden contando desde a = 10 (g = 0x10 … z = 0x23):
    no choca con ningún 0xA0 … 0xF0."""
    if clave[2] in "abcdef":
        letra = int(clave[2], 16) << 4
    elif "g" <= clave[2] <= "z":
        letra = ord(clave[2]) - ord("a") + 10
    else:
        raise ErrorIP(f"la letra {clave[2]} no cabe en el byte de la letra del ID")
    mayor, menor = (int(x) for x in str(version).split("."))
    return int(clave[:2], 16) << 24 | letra << 16 | mayor << 8 | menor


def evalua_expr(expr, pars):
    """Valor de una expresión de parámetros (enteros, + - * / << >> paréntesis, clog2)."""
    if isinstance(expr, int):
        return expr
    texto = str(expr).replace("$clog2", "clog2")
    if not re.fullmatch(r"[\w\s+\-*/()<>%,]+", texto):
        raise ErrorIP(f"expresión no admitida: {expr}")
    entorno = {k: v["valor"] for k, v in pars.items() if isinstance(v["valor"], int)}
    entorno["clog2"] = lambda n: max(0, (int(n) - 1).bit_length())
    return int(eval(texto.replace("/", "//"), {"__builtins__": {}}, entorno))


def _bits(texto):
    hi, _, lo = str(texto).partition(":")
    return int(lo or hi), int(hi)


def puertos_nucleo(d) -> dict:
    """{puerto: (dirección «input»/«output», ancho)} del núcleo con los parámetros del ip.yaml."""
    n, carpeta = d["nucleo"], d["dir"]
    dir_b = CONSTRUCCION / d["carpeta"] / "puertos"
    dir_b.mkdir(parents=True, exist_ok=True)
    pars = {k: v["valor"] for k, v in d["parametros"].items() if isinstance(v["valor"], int)}
    if n["lenguaje"] == "verilog":
        # yosys no acepta chparam con un valor negativo: esos se quedan con el del RTL al leer los puertos
        pars = {k: v for k, v in pars.items() if v >= 0}
        js = dir_b / "puertos.json"
        for f in n["datos"]:
            shutil.copy(carpeta / f, dir_b / Path(f).name)
        lectura = "; ".join(f"read_verilog -sv {carpeta / f}" for f in n["ficheros"])
        ch = " ".join(f"-set {k} {v}" for k, v in pars.items())
        orden = lectura + (f"; chparam {ch} {n['modulo']}" if ch else "")
        p = ejecuta([BIN / "yowasp-yosys", "-q", "-p", orden, "-p", f"hierarchy -top {n['modulo']}; proc; write_json {js}"],
                    dir_b, 300)
        if p.returncode:
            raise ErrorIP(f"yosys no lee el núcleo: {p.stderr[-800:]}")
        mods = json.loads(js.read_text())["modules"]
        top = n["modulo"] if n["modulo"] in mods else next(
            k for k, v in mods.items() if int(str(v.get("attributes", {}).get("top", "0")), 2 if
                                              set(str(v.get("attributes", {}).get("top", "0"))) <= {"0", "1"} else 10))
        m = mods[top]["ports"]
        return {k: (v["direction"], len(v["bits"])) for k, v in m.items()}
    # VHDL: la declaración de la entidad que imprime ghdl --synth, con los anchos evaluados
    gen = [f"-g{k}={v}" for k, v in pars.items()]
    p = ejecuta(["ghdl", "--synth", "--std=08", *gen, *[carpeta / f for f in n["ficheros"]], "-e", n["modulo"]],
                dir_b, 300)
    if p.returncode:
        raise ErrorIP(f"ghdl --synth no lee el núcleo: {p.stderr[-800:]}")
    m = re.search(rf"entity {n['modulo']} is.*?port \((.*?)\);\s*end entity", p.stdout, re.S | re.I)
    if not m:
        raise ErrorIP("no encuentro la entidad en la salida de ghdl --synth")
    gpars = {k: {"valor": v} for k, v in pars.items()}
    gm = re.search(rf"entity {n['modulo']} is\s*generic \((.*?)\);\s*port", p.stdout, re.S | re.I)
    for g in (gm.group(1).split(";") if gm else []):
        gg = re.match(r"\s*(\w+)\s*:\s*\w+\s*:=\s*(\d+)", g)
        if gg and gg.group(1) not in gpars:
            gpars[gg.group(1)] = {"valor": int(gg.group(2))}
    out = {}
    for decl in m.group(1).split(";"):
        dd = re.match(r"\s*(\w+)\s*:\s*(in|out)\s+(.*)$", decl.strip(), re.S)
        if not dd:
            continue
        tipo = dd.group(3)
        r = re.search(r"\((.*)\s+downto\s+(.*)\)", tipo)
        ancho = evalua_expr(r.group(1).replace(" (", "("), gpars) - evalua_expr(r.group(2), gpars) + 1 if r else 1
        out[dd.group(1)] = ("input" if dd.group(2) == "in" else "output", ancho)
    return out


NATIVOS = {   # sufijo, dirección vista desde el núcleo (esclavo), obligatorio
    "axi4lite": [("awaddr", "input", 1), ("awprot", "input", 0), ("awvalid", "input", 1), ("awready", "output", 1),
                 ("wdata", "input", 1), ("wstrb", "input", 1), ("wvalid", "input", 1), ("wready", "output", 1),
                 ("bresp", "output", 1), ("bvalid", "output", 1), ("bready", "input", 1), ("araddr", "input", 1),
                 ("arprot", "input", 0), ("arvalid", "input", 1), ("arready", "output", 1), ("rdata", "output", 1),
                 ("rresp", "output", 1), ("rvalid", "output", 1), ("rready", "input", 1)],
    "axi4": [("awid", "input", 0), ("awaddr", "input", 1), ("awlen", "input", 0), ("awsize", "input", 0),
             ("awburst", "input", 0), ("awlock", "input", 0), ("awcache", "input", 0), ("awprot", "input", 0),
             ("awqos", "input", 0), ("awvalid", "input", 1), ("awready", "output", 1), ("wdata", "input", 1),
             ("wstrb", "input", 1), ("wlast", "input", 0), ("wvalid", "input", 1), ("wready", "output", 1),
             ("bid", "output", 0), ("bresp", "output", 1), ("bvalid", "output", 1), ("bready", "input", 1),
             ("arid", "input", 0), ("araddr", "input", 1), ("arlen", "input", 0), ("arsize", "input", 0),
             ("arburst", "input", 0), ("arlock", "input", 0), ("arcache", "input", 0), ("arprot", "input", 0),
             ("arqos", "input", 0), ("arvalid", "input", 1), ("arready", "output", 1), ("rid", "output", 0),
             ("rdata", "output", 1), ("rresp", "output", 1), ("rlast", "output", 0), ("rvalid", "output", 1),
             ("rready", "input", 1)],
    "avalon": [("address", "input", 1), ("read", "input", 1), ("write", "input", 1), ("writedata", "input", 1),
               ("byteenable", "input", 0), ("readdata", "output", 1), ("waitrequest", "output", 0),
               ("readdatavalid", "output", 0)],
    "wishbone": [("cyc_i", "input", 1), ("stb_i", "input", 1), ("we_i", "input", 1), ("adr_i", "input", 1),
                 ("sel_i", "input", 0), ("dat_i", "input", 1), ("dat_o", "output", 1), ("ack_o", "output", 1),
                 ("err_o", "output", 0)],
}
VARIANTE_NATIVA = {"axi4lite": "axi", "axi4": "axi", "avalon": "avalon", "wishbone": "wb"}


RE_TROZO = re.compile(r"^(\w+)\[(\d+)(?::(\d+))?\]$")


def trozo(ref):
    """«tx_datos[63:32]» → ("tx_datos", 63, 32); «s_tvalid[1]» → ("s_tvalid", 1, 1); «x» → ("x", None, None)."""
    m = RE_TROZO.match(str(ref).lstrip("~"))
    if not m:
        return str(ref).lstrip("~"), None, None
    hi, lo = int(m.group(2)), int(m.group(3) if m.group(3) is not None else m.group(2))
    return m.group(1), max(hi, lo), min(hi, lo)


def _lista(v):
    return [] if v is None else ([v] if isinstance(v, str) else list(v))


# ---------------------------------------------------------------- Vitis HLS
VITIS_HLS = Path("/tools/Xilinx2/Vitis_HLS/2024.2")
ACCESO_HLS = {"Read/Write": "rw", "Read": "ro", "Read/COR": "ro", "Read/TOW": "w1c", "Read/Write/COH": "pulso",
              "Read/Write/SC": "pulso", "Write": "pulso"}


def _top_hls(y):
    return f"{y['nombre']}_hls"


def hls_cpp(d_y):
    """La función top que se sintetiza: llama a la del diseño y le pone s_axi_control (ap_ctrl_hs) y AXI4-Stream."""
    h = d_y["hls"]
    args = ", ".join(f"{a['tipo']} {a['nombre']}" for a in h["argumentos"])
    L = [f"// {GEN}", f"// La IP de Vitis HLS: {h['funcion']}() del diseño con s_axi_control (ap_ctrl_hs) y "
         "AXI4-Stream.", *[f'#include "{Path(c).name}"' for c in h.get("incluye", [])][:1], "",
         f"void {_top_hls(d_y)}({args}) {{"]
    for a in h["argumentos"]:
        L.append(f"#pragma HLS INTERFACE mode={a.get('interfaz', 'axis')} port={a['nombre']}"
                 + (" bundle=control" if a.get("interfaz") == "s_axilite" else ""))
    L += ["#pragma HLS INTERFACE mode=s_axilite port=return bundle=control",
          f"    {h['funcion']}({', '.join(a['nombre'] for a in h['argumentos'])});", "}", ""]
    return "\n".join(L)


def hls(diseno: Path) -> dict:
    """Vitis HLS (csynth y export_design -format ip_catalog), bajo el flock de Vivado y con tope de 8 GB. Copia el
    Verilog a ip/hls/verilog/ y la cabecera de registros a ip/hls/; la IP del catálogo queda en
    .construccion/ip/NNx/hls/prj/sol/impl/ip/."""
    diseno = Path(diseno).resolve()
    y = yaml.safe_load((diseno / "ip.yaml").read_text(encoding="utf-8"))
    h, top = y["hls"], _top_hls(y)
    dir_b = CONSTRUCCION / diseno.name / "hls"
    if dir_b.exists():
        shutil.rmtree(dir_b)
    dir_b.mkdir(parents=True)
    for f in h["fuentes"] + h.get("incluye", []):
        shutil.copy(diseno / f, dir_b / Path(f).name)
    (diseno / "ip" / "hls").mkdir(parents=True, exist_ok=True)
    cpp = hls_cpp(y)
    (diseno / "ip" / "hls" / f"{top}.cpp").write_text(cpp, encoding="utf-8")
    (dir_b / f"{top}.cpp").write_text(cpp, encoding="utf-8")
    fuentes = [Path(f).name for f in h["fuentes"]] + [f"{top}.cpp"]
    tcl = ["open_project -reset prj", f"set_top {top}", *[f"add_files {f}" for f in fuentes],
           "open_solution -reset sol -flow_target vivado", "set_part xck26-sfvc784-2LV-c",
           f"create_clock -period {1000 / h.get('mhz', 300):.3f} -name ap_clk", "csynth_design",
           f"config_export -format ip_catalog -vendor {VENDOR} -library {LIBRERIA} -version {y.get('version', '1.0')} "
           f"-ipname {y['nombre']}_axi -display_name {_tcl(y['titulo'] + ' (Vitis HLS)')}",
           "export_design -format ip_catalog", "exit"]
    (dir_b / "run.tcl").write_text("\n".join(tcl) + "\n", encoding="utf-8")
    espera = ('while [ "$(awk \'/MemAvailable/{print int($2/1048576)}\' /proc/meminfo)" -lt 20 ]; do '
              'echo "esperando memoria" >&2; sleep 60; done; exec "$@"')
    t0 = time.time()
    p = ejecuta(["flock", CERROJO, "sh", "-c", espera, "sh", "bash", "-c",
                 f"source {VITIS_HLS}/settings64.sh && vitis_hls -f run.tcl"], dir_b, 3600)
    (dir_b / "salida.log").write_text(p.stdout + p.stderr, encoding="utf-8")
    ipdir = dir_b / "prj" / "sol" / "impl" / "ip"
    if p.returncode or not (ipdir / "component.xml").is_file():
        raise ErrorIP(f"Vitis HLS falla ({p.returncode}{', memoria agotada' if p.memoria_agotada else ''}): "
                      f"{(p.stdout + p.stderr)[-1500:]}")
    ver = diseno / "ip" / "hls" / "verilog"
    if ver.exists():
        shutil.rmtree(ver)
    ver.mkdir(parents=True)
    for f in sorted((dir_b / "prj" / "sol" / "syn" / "verilog").glob("*.v")):
        shutil.copy(f, ver / f.name)
    hw = next(ipdir.glob("drivers/*/src/x*_hw.h"))
    shutil.copy(hw, diseno / "ip" / "hls" / "registros_hw.h")
    info = {"segundos": round(time.time() - t0, 1), "top": top, "ip": str(ipdir), "vitis_hls": "2024.2"}
    (diseno / "ip" / "hls" / "hls.json").write_text(json.dumps(info, indent=1) + "\n", encoding="utf-8")
    return info


def registros_hls(hw: Path) -> list[dict]:
    """El mapa de s_axi_control desde la cabecera que escribe Vitis HLS (x<top>_hw.h): nada se teclea."""
    regs, actual = [], None
    for ln in hw.read_text(encoding="utf-8").splitlines():
        m = re.match(r"//\s*0x([0-9a-fA-F]+)\s*:\s*(.+?)\s*$", ln)
        if m:
            nombre = {0: "CTRL", 4: "GIE", 8: "IER", 12: "ISR"}.get(int(m.group(1), 16), f"R{int(m.group(1), 16):02X}")
            actual = {"nombre": nombre, "desp": int(m.group(1), 16), "descripcion": re.sub(r"\s*\(.*\)", "", m.group(2)),
                      "campos": []}
            regs.append(actual)
            continue
        m = re.match(r"//\s*bit\s+(\d+)(?:\s*~\s*(\d+))?\s*-\s*(.+?)\s*\(([^)]+)\)\s*$", ln)
        if m and actual is not None:
            lo = int(m.group(1))
            hi = int(m.group(2)) if m.group(2) else lo
            if hi < lo:
                lo, hi = hi, lo
            nom = re.sub(r"[^A-Za-z0-9]+", "_", m.group(3)).strip("_").upper()
            nom = {"GLOBAL_INTERRUPT_ENABLE": "GIE", "ENABLE_AP_DONE_INTERRUPT": "AP_DONE",
                   "ENABLE_AP_READY_INTERRUPT": "AP_READY"}.get(nom, nom)
            actual["campos"].append({"nombre": nom, "bits": f"{hi}:{lo}" if hi != lo else str(lo),
                                     "acceso": ACCESO_HLS.get(m.group(4).strip(), "ro"), "reset": 0,
                                     "descripcion": f"{m.group(3)} ({m.group(4)})"})
    return [r for r in regs if r["campos"]]


def completa_hls(diseno, y):
    """El ip.yaml de un diseño HLS, completado con lo que sale de Vitis HLS (ip.py --hls): núcleo, bus nativo
    (s_axi_control), flujos, interrupción y mapa."""
    h = y["hls"]
    top = _top_hls(y)
    ver = Path(diseno) / "ip" / "hls" / "verilog"
    hw = Path(diseno) / "ip" / "hls" / "registros_hw.h"
    if not ver.is_dir() or not hw.is_file():
        raise ErrorIP(f"falta lo que da Vitis HLS: ejecuta herramientas/ip.py hdl/{Path(diseno).name} --hls")
    y = dict(y)
    y["nucleo"] = {"modulo": top, "ficheros": [f"ip/hls/verilog/{f.name}" for f in sorted(ver.glob("*.v"))],
                   "datos": [f"ip/hls/verilog/{f.name}" for f in sorted(ver.glob("*.dat"))],
                   "reloj": "ap_clk", "reset": {"puerto": "ap_rst_n", "activo": "bajo"}}
    y["nativo"] = {"bus": "axi4lite", "prefijo": "s_axi_control_", "mayusculas": True, "error": False}
    fl = {"entrada": [], "salida": []}
    for a in h["argumentos"]:
        if a.get("interfaz", "axis") != "axis":
            continue
        f = {"nombre": a["nombre"], "datos": f"{a['nombre']}_TDATA", "valido": f"{a['nombre']}_TVALID",
             "listo": f"{a['nombre']}_TREADY", "signo": bool(a.get("signo"))}
        fl["entrada" if a.get("sentido", "entrada") == "entrada" else "salida"].append(f)
    y["flujos"] = fl
    y["interrupciones"] = [{"nombre": "irq", "puerto": "interrupt"}]
    y["registros"] = registros_hls(hw)
    y["hls_nombres"] = {"vlnv": f"{VENDOR}:{LIBRERIA}:{y['nombre']}_axi:{y.get('version', '1.0')}",
                        "s_axi": "s_axi_control", "aclk": "ap_clk", "aresetn": "ap_rst_n",
                        "flujo": {f["nombre"]: f["nombre"] for f in fl["entrada"] + fl["salida"]},
                        "irq": {"irq": "interrupt"}, "conduit": {}, "relojes": {}}
    return y


def lee(diseno: Path, puertos=None) -> dict:
    """ip.yaml normalizado: registros con desplazamientos y bits asignados, flujos y ligaduras comprobadas."""
    diseno = Path(diseno).resolve()
    y = yaml.safe_load((diseno / "ip.yaml").read_text(encoding="utf-8"))
    if y.get("compuesta"):
        raise ErrorIP("una IP compuesta no se genera con ip.py: la construye ip_vivado.py (diseño de bloques)")
    if y.get("hls"):
        y = completa_hls(diseno, y)
    clave = clave_de(diseno)
    d = {"dir": diseno, "carpeta": diseno.name, "clave": clave, "nombre": y["nombre"], "titulo": y["titulo"],
         "version": str(y.get("version", "1.0")), "descripcion": y.get("descripcion", y["titulo"]),
         "hls": y.get("hls"), "hls_nombres": y.get("hls_nombres")}
    if not re.fullmatch(r"[a-z][a-z0-9_]*", d["nombre"]):
        raise ErrorIP(f"nombre {d['nombre']!r}: minúsculas, cifras y _")
    d["id"] = identificador(clave, d["version"])
    d["vlnv"] = f"{VENDOR}:{LIBRERIA}:{d['nombre']}_axi:{d['version']}"
    d["modelo"] = y.get("modelo", "modelo.py")
    n = dict(y["nucleo"])
    n.setdefault("datos", [])
    n.setdefault("fijos", {})
    n.setdefault("reloj", None)
    n["lenguaje"] = "vhdl" if all(Path(f).suffix in (".vhd", ".vhdl") for f in n["ficheros"]) else "verilog"
    rs = n.get("reset", "rst" if n["reloj"] else None)
    n["reset"] = None if rs is None else (dict(rs) if isinstance(rs, dict) else {"puerto": rs})
    if n["reset"]:
        n["reset"].setdefault("activo", "alto")
    d["nucleo"] = n
    d["parametros"] = {k: {"valor": v["valor"], "expone": bool(v.get("expone")), "descripcion": v.get("descripcion", "")}
                       for k, v in (y.get("parametros") or {}).items()}
    expuestos = {k for k, v in d["parametros"].items() if v["expone"]}
    d["puertos"] = puertos if puertos is not None else puertos_nucleo(d)
    P = d["puertos"]

    def puerto(nombre, direccion, que):
        base, hi, lo = trozo(nombre)
        if base not in P:
            raise ErrorIP(f"{que}: el núcleo no tiene el puerto {base}")
        if P[base][0] != direccion:
            raise ErrorIP(f"{que}: {base} es {P[base][0]} y debería ser {direccion}")
        if hi is not None:
            if hi >= P[base][1]:
                raise ErrorIP(f"{que}: {nombre} se sale de {base} ({P[base][1]} bits)")
            return hi - lo + 1
        return P[base][1]

    def expresion(texto, direccion, que):
        """Expresión de puertos del núcleo (con trozos) y de «@<flujo>.valido»: ~ & | ^ ! ( ). En Verilog."""
        texto = str(texto)
        if not re.fullmatch(r"[\w\s~&|^!()@.\[\]:]+", texto):
            raise ErrorIP(f"{que}: expresión no admitida: {texto}")
        def rep(m):
            t = m.group(0)
            if t.startswith("@"):
                fl_, _, campo_ = t[1:].partition(".")
                if campo_ != "valido":
                    raise ErrorIP(f"{que}: {t}: solo @<flujo>.valido")
                return f"s_{fl_}_valid"
            base = trozo(t)[0]
            if base in P and P[base][0] != direccion and direccion == "output":
                pass   # también una entrada del núcleo (lo que le da la IP en ese ciclo): «listo & ~cfg_we»
            else:
                puerto(t, direccion, que)
            return f"n_{t}"
        return re.sub(r"@\w+\.\w+|[A-Za-z_]\w*(?:\[\d+(?::\d+)?\])?", rep, texto).replace("!", "~")

    def wn(ref):
        base, hi, lo = trozo(ref)
        return P[base][1] if hi is None else hi - lo + 1

    # anchos que cambian con un parámetro expuesto: expresión en Verilog, comprobada con el valor por defecto
    d["anchos"] = {}
    for p, e in (n.get("anchos") or {}).items():
        e = str(e)
        if p not in P:
            raise ErrorIP(f"anchos: el núcleo no tiene el puerto {p}")
        libres = set(re.findall(r"[A-Za-z_]\w*", e.replace("$clog2", ""))) - {"clog2"}
        if libres - expuestos:
            raise ErrorIP(f"anchos.{p}: {e} usa parámetros no expuestos ({', '.join(sorted(libres - expuestos))})")
        if evalua_expr(e, d["parametros"]) != P[p][1]:
            raise ErrorIP(f"anchos.{p}: {e} vale {evalua_expr(e, d['parametros'])} y el puerto tiene {P[p][1]}")
        d["anchos"][p] = e.replace("$clog2", "clog2").replace("clog2", "$clog2")

    def we(p):
        return d["anchos"].get(p, str(wn(p)))

    def suma(ps):
        es = [we(p) for p in ps]
        if all(e.isdigit() for e in es):
            return str(sum(int(e) for e in es))
        if len(ps) > 1:
            raise ErrorIP(f"{'+'.join(ps)}: varios puertos juntos y alguno con ancho variable")
        return es[0]

    def relleno(e):
        return str(8 * math.ceil(int(e) / 8)) if e.isdigit() else f"((({e})+7)/8*8)"

    # dominios de reloj además del de control (el del bus)
    d["relojes"] = []
    for r in y.get("relojes") or []:
        r = dict(r)
        puerto(r["puerto"], "input", f"reloj {r['nombre']}")
        rr = r.get("reset")
        r["reset"] = None if rr is None else (dict(rr) if isinstance(rr, dict) else {"puerto": rr})
        if r["reset"]:
            r["reset"].setdefault("activo", "alto")
            puerto(r["reset"]["puerto"], "input", f"reset de {r['nombre']}")
        r.setdefault("mhz", 150 if not d["relojes"] else 75)
        d["relojes"].append(r)
    dominios = {r["nombre"] for r in d["relojes"]}
    if not n["reloj"] and not d["relojes"]:
        raise ErrorIP("el núcleo necesita reloj (nucleo.reloj) o relojes")

    def dominio(x, que):
        r = x.get("reloj")
        if r is not None and r not in dominios:
            raise ErrorIP(f"{que}: el reloj {r} no está en relojes")
        if r is None and not n["reloj"]:
            raise ErrorIP(f"{que}: sin reloj, y el núcleo no tiene nucleo.reloj")
        return r

    # flujos
    d["entradas"], d["salidas"] = [], []
    fl = y.get("flujos") or {}
    for f in fl.get("entrada") or []:
        f = dict(f)
        q = f"flujo {f['nombre']}"
        f["partes"] = _lista(f["datos"])
        for p in f["partes"]:
            puerto(p, "input", q)
        f["ancho"], f["ancho_e"] = sum(wn(p) for p in f["partes"]), suma(f["partes"])
        if f.get("carril"):   # cada puerto en su carril de «carril» bits (el primero, en los bits bajos)
            C = int(f["carril"])
            if any(not we(p).isdigit() or int(we(p)) > C for p in f["partes"]):
                raise ErrorIP(f"{q}: carril {C}: algún puerto es más ancho o de ancho variable")
            f["carril"] = C
            f["ancho"] = C * len(f["partes"])
            f["ancho_e"] = str(f["ancho"])
        if f.get("pide"):   # el núcleo pide la palabra (sin valido): FIFO delante y aviso de subdesborde
            if f.get("valido") or f.get("listo"):
                raise ErrorIP(f"{q}: con pide, ni valido ni listo")
            puerto(f["pide"], "output", q)
            f["fifo"] = int(f.get("fifo", 4))
            if f["fifo"] & (f["fifo"] - 1) or f["fifo"] < 2:
                raise ErrorIP(f"{q}: fifo debe ser potencia de 2, ≥ 2")
            f["fifo_aw"] = f["fifo"].bit_length() - 1
        elif f.get("valido"):
            puerto(f["valido"], "input", q)
        else:
            raise ErrorIP(f"{q}: sin valido (ni pide); si el núcleo toma un dato en cada ciclo, es un conduit de "
                          "entrada (el banco le da una lista ciclo a ciclo: prueba.flujo[].conduits)")
        if f.get("listo"):
            f["listo_v"] = expresion(f["listo"], "output", q)
        if f.get("intervalo"):
            f["intervalo"] = int(f["intervalo"])
        if f.get("ultimo"):
            if str(f["ultimo"]).startswith("@"):
                raise ErrorIP(f"{q}: «@cada» solo en flujos de salida")
            puerto(f["ultimo"], "input", q)
        f["tiene_last"] = bool(f.get("ultimo"))
        f["upartes"] = _lista(f.get("usuario"))
        for p in f["upartes"]:
            puerto(p, "input", q)
        if f["upartes"]:
            f["ancho_usuario"], f["uw_e"] = sum(wn(p) for p in f["upartes"]), suma(f["upartes"])
        f["dw"] = 8 * math.ceil(f["ancho"] / 8)
        f["dw_e"] = relleno(f["ancho_e"])
        f["reloj"] = dominio(f, q)
        d["entradas"].append(f)
    for f in fl.get("salida") or []:
        f = dict(f)
        q = f"flujo {f['nombre']}"
        f["partes"] = _lista(f["datos"])
        for p in f["partes"]:
            puerto(p, "output", q)
        f["ancho"], f["ancho_e"] = sum(wn(p) for p in f["partes"]), suma(f["partes"])
        if f.get("carril"):   # cada puerto en su carril de «carril» bits (el primero, en los bits bajos)
            C = int(f["carril"])
            if any(not we(p).isdigit() or int(we(p)) > C for p in f["partes"]):
                raise ErrorIP(f"{q}: carril {C}: algún puerto es más ancho o de ancho variable")
            f["carril"] = C
            f["ancho"] = C * len(f["partes"])
            f["ancho_e"] = str(f["ancho"])
        puerto(f["valido"], "output", q)
        if f.get("listo"):
            puerto(f["listo"], "input", q)
            if f.get("pide"):
                raise ErrorIP(f"{q}: listo o pide, no los dos")
        else:
            f["fifo"] = int(f.get("fifo", 16))
            if f["fifo"] & (f["fifo"] - 1) or f["fifo"] < 4:
                raise ErrorIP(f"{q}: fifo debe ser potencia de 2, ≥ 4")
            f["fifo_aw"] = f["fifo"].bit_length() - 1
        if f.get("pide"):
            puerto(f["pide"], "input", q)
            f["latencia"] = int(f.get("latencia", 1))
        f["reloj"] = dominio(f, q)
        if f.get("credito"):
            e = next((x for x in d["entradas"] if x["nombre"] == f["credito"]), None)
            if e is None:
                raise ErrorIP(f"{q}: el crédito es de una entrada que no existe ({f['credito']})")
            if e["reloj"] != f["reloj"]:
                raise ErrorIP(f"{q}: crédito entre dominios de reloj distintos ({e['reloj']} y {f['reloj']})")
            if f.get("listo"):
                raise ErrorIP(f"{q}: el crédito necesita el FIFO de salida (sin listo)")
        m_, _, n_ = str(f.get("relacion", "1:1")).partition(":")
        f["rel"] = (int(m_), int(n_ or 1))
        if f["rel"] != (1, 1) and not f.get("credito"):
            raise ErrorIP(f"{q}: relacion solo tiene sentido con credito")
        u = f.get("ultimo")
        f["cada"] = None
        if u and str(u).startswith("@"):
            mm = re.fullmatch(r"@cada\s+(.+)", str(u))
            if not mm:
                raise ErrorIP(f"{q}: ultimo «{u}»: un puerto o «@cada N»")
            f["cada"] = mm.group(1).strip()
            f["cada_num"] = evalua_expr(f["cada"], d["parametros"])
        elif u:
            puerto(u, "output", q)
        f["tiene_last"] = bool(u)
        f["upartes"] = _lista(f.get("usuario"))
        for p in f["upartes"]:
            puerto(p, "output", q)
        if f["upartes"]:
            f["ancho_usuario"], f["uw_e"] = sum(wn(p) for p in f["upartes"]), suma(f["upartes"])
        f["dw"] = 8 * math.ceil(f["ancho"] / 8)
        f["dw_e"] = relleno(f["ancho_e"])
        d["salidas"].append(f)
    internas = {}
    for f in d["entradas"]:
        if f.get("pide"):
            internas[f"@{f['nombre']}.subdesborde"] = ("w1c", 1, f["reloj"])
            internas[f"@{f['nombre']}.ocupacion"] = ("ro", f["fifo_aw"] + 1, f["reloj"])
    for f in d["salidas"]:
        if not f.get("listo"):
            internas[f"@{f['nombre']}.ocupacion"] = ("ro", f["fifo_aw"] + 1, f["reloj"])
            internas[f"@{f['nombre']}.desborde"] = ("w1c", 1, f["reloj"])

    # bus nativo: el núcleo ya es un esclavo de bus (13a, 14a, 19a, la IP de Vitis HLS)
    nat = y.get("nativo")
    d["nativo"] = None
    if nat:
        nat = dict(nat)
        if nat["bus"] not in NATIVOS:
            raise ErrorIP(f"nativo.bus: {nat['bus']} (axi4lite, avalon o wishbone)")
        pre, mayus = nat.get("prefijo", ""), bool(nat.get("mayusculas"))
        nat["puertos"] = {}
        for suf, di, obligatorio in NATIVOS[nat["bus"]]:
            nombre = pre + (suf.upper() if mayus else suf)
            if nombre in P:
                puerto(nombre, di, "nativo")
                nat["puertos"][suf] = nombre
            elif obligatorio:
                raise ErrorIP(f"nativo: el núcleo no tiene {nombre}")
        ap = nat["puertos"]["awaddr" if nat["bus"] in ("axi4lite", "axi4") else "address" if nat["bus"] == "avalon"
                            else "adr_i"]
        nat["aw"] = P[ap][1] if nat["bus"] in ("axi4lite", "axi4") else P[ap][1] + 2
        if nat["bus"] == "axi4" and P[nat["puertos"]["wdata"]][1] != 32:
            raise ErrorIP("nativo axi4: de momento, datos de 32 bits")
        if nat["bus"] == "avalon" and "readdatavalid" not in nat["puertos"]:
            nat.setdefault("latencia_lectura", 1)
        nat["variante"] = VARIANTE_NATIVA[nat["bus"]]
        d["nativo"] = nat

    # registros
    regs = []
    if not nat:
        regs.append({"nombre": "ID", "desp": 0, "descripcion": f"Identificador: {clave.upper()}, versión {d['version']}",
                     "campos": [{"nombre": "VALOR", "bits": "31:0", "acceso": "const", "valor": d["id"],
                                 "descripcion": f"Identificador: {clave.upper()}, versión {d['version']}"}]})
    for r in y.get("registros") or []:
        r = dict(r)
        if r["nombre"] == "ID" and not nat:
            raise ErrorIP("el registro ID lo pone el generador")
        if "campos" not in r:
            c = {k: r.pop(k) for k in list(r) if k not in ("nombre", "desp", "descripcion")}
            c["nombre"], c["descripcion"] = "VALOR", c.get("descripcion", r.get("descripcion", ""))
            r["campos"] = [c]
        r.setdefault("descripcion", r["nombre"])
        r["campos"] = [dict(c) for c in r["campos"]]
        regs.append(r)
    usados = {0} if not nat else set()
    for r in regs:
        if "desp" in r:
            if r["desp"] % 4 or (r["desp"] in usados and not (r["nombre"] == "ID" and not nat)):
                raise ErrorIP(f"{r['nombre']}: desplazamiento {r['desp']} repetido o no alineado")
            usados.add(r["desp"])
    sig = 0 if nat else 4
    for r in regs:
        if "desp" not in r:
            while sig in usados:
                sig += 4
            r["desp"] = sig
            usados.add(sig)
        ocupados, libre = 0, 0
        for c in r["campos"]:
            c.setdefault("descripcion", "")
            if c["acceso"] not in ACCESOS:
                raise ErrorIP(f"{r['nombre']}.{c['nombre']}: acceso {c['acceso']}")
            q = f"{r['nombre']}.{c['nombre']}"
            if c.get("baja"):   # w1c en el flanco de bajada de una salida de nivel
                if c["acceso"] != "w1c" or c.get("pone"):
                    raise ErrorIP(f"{q}: baja va en un w1c, en lugar de pone")
                c["pone"] = c["baja"]
            fuente = c.get("puerto") or c.get("pone")
            if c.get("captura"):
                if c["acceso"] != "ro":
                    raise ErrorIP(f"{q}: captura va en un ro")
                puerto(c["captura"], "output", q)
            if nat:
                if fuente:
                    raise ErrorIP(f"{q}: con bus nativo el mapa es del núcleo: sin puerto ni pone")
                anch = c.get("ancho", 1 if c["acceso"] != "const" else 32)
            elif c["acceso"] in ("rw", "pulso") and c.get("puerto"):
                anch = puerto(c["puerto"], "input", q)
            elif c["acceso"] in ("ro", "w1c") and fuente and fuente.startswith("@"):
                if fuente not in internas:
                    raise ErrorIP(f"{q}: {fuente} no existe (@<salida con FIFO>.ocupacion|desborde, "
                                  "@<entrada con pide>.ocupacion|subdesborde)")
                anch = internas[fuente][1]
                if internas[fuente][2] and c.get("reloj") != internas[fuente][2]:
                    raise ErrorIP(f"{q}: {fuente} va con el reloj {internas[fuente][2]}: pon «reloj: {internas[fuente][2]}»")
            elif c["acceso"] == "ro":
                if not c.get("puerto"):
                    raise ErrorIP(f"{q}: un ro necesita puerto")
                anch = puerto(c["puerto"], "output", q)
            elif c["acceso"] == "w1c":
                if not c.get("pone"):
                    raise ErrorIP(f"{q}: un w1c necesita pone")
                anch = puerto(c["pone"], "output", q)
            else:
                anch = c.get("ancho", 1 if c["acceso"] != "const" else 32)
            if c.get("reloj"):
                if c["reloj"] not in dominios:
                    raise ErrorIP(f"{q}: el reloj {c['reloj']} no está en relojes")
                if c["acceso"] not in ("ro", "rw", "w1c") or not fuente or (c["acceso"] == "w1c" and c.get("baja")):
                    raise ErrorIP(f"{q}: solo un ro, un rw con puerto o un w1c con pone pueden ir en otro dominio "
                                  "(se sincronizan)")
            if "bits" in c:
                c["lsb"], c["msb"] = _bits(c["bits"])
            else:
                w = int(c.get("ancho", anch))
                c["lsb"], c["msb"] = libre, libre + w - 1
            c["ancho"] = c["msb"] - c["lsb"] + 1
            if not nat and c["acceso"] in ("rw", "pulso", "ro", "w1c") and fuente and c["ancho"] != anch:
                raise ErrorIP(f"{q}: {c['ancho']} bits y el puerto {fuente} tiene {anch}")
            libre = c["msb"] + 1
            if c["acceso"] == "const":
                c["valor_num"] = evalua_expr(c.get("valor", 0), d["parametros"])
                c["reset"] = c["valor_num"]
            c.setdefault("reset", 0)
            m = ((1 << c["ancho"]) - 1) << c["lsb"]
            if not 0 <= c["lsb"] <= c["msb"] < 32 or ocupados & m:
                raise ErrorIP(f"{q}: bits fuera de 0..31 o solapados")
            if not 0 <= c["reset"] < (1 << c["ancho"]):
                raise ErrorIP(f"{q}: reset {c['reset']} no cabe en {c['ancho']} bits")
            ocupados |= m
            c["senal"] = f"c_{r['nombre']}_{c['nombre']}".lower()
    d["registros"] = sorted(regs, key=lambda r: r["desp"])
    if nat:
        d["aw"] = nat["aw"]
        if regs and max(r["desp"] for r in regs) >= 1 << d["aw"]:
            raise ErrorIP("un registro cae fuera del espacio de direcciones del bus nativo")
    else:
        fin = max(r["desp"] for r in regs) + 4
        d["aw"] = max(4, (fin - 1).bit_length())
    d["campos"] = {f"{r['nombre']}.{c['nombre']}": c for r in d["registros"] for c in r["campos"]}

    def campo(nombre, que, accesos):
        if nombre not in d["campos"]:
            raise ErrorIP(f"{que}: no existe el campo {nombre} (REG.CAMPO)")
        c = d["campos"][nombre]
        if c["acceso"] not in accesos or c["ancho"] != 1:
            raise ErrorIP(f"{que}: {nombre} debe ser un bit {'/'.join(accesos)}")
        return c

    if n.get("habilita"):
        if nat:
            raise ErrorIP("habilita: con bus nativo, no (el núcleo decide)")
        campo(n["habilita"], "habilita", ("rw",))
    if n["reset"]:
        puerto(n["reset"]["puerto"], "input", "reset")
    if n["reloj"]:
        puerto(n["reloj"], "input", "reloj")
    d["irqs"] = []
    for i in y.get("interrupciones") or []:
        i = dict(i)
        i["fuente"] = _lista(i.get("fuente"))
        if i.get("puerto"):
            puerto(i["puerto"], "output", f"interrupción {i['nombre']}")
            if i["fuente"] or i.get("habilita"):
                raise ErrorIP(f"interrupción {i['nombre']}: puerto, o fuente y habilita; no las dos cosas")
        elif nat:
            raise ErrorIP(f"interrupción {i['nombre']}: con bus nativo, la da un puerto del núcleo")
        else:
            if not i["fuente"]:
                raise ErrorIP(f"interrupción {i['nombre']}: sin fuente ni puerto")
            for s in i["fuente"]:
                campo(s, f"interrupción {i['nombre']}", ("w1c", "ro"))
            if i.get("habilita"):
                campo(i["habilita"], f"interrupción {i['nombre']}", ("rw",))
        d["irqs"].append(i)
    d["conduits"] = []
    for c in y.get("conduits") or []:
        c = dict(c)
        base = trozo(c["puerto"])[0]
        if base not in P:
            raise ErrorIP(f"conduit {c['nombre']}: el núcleo no tiene {c['puerto']}")
        c["dir"] = P[base][0]
        c["ancho"] = puerto(c["puerto"], c["dir"], f"conduit {c['nombre']}")
        d["conduits"].append(c)
    # todas las entradas del núcleo deben tener quien las gobierne, bit a bit (los trozos cuentan)
    refs = list(n["fijos"]) + ([n["reset"]["puerto"]] if n["reset"] else []) + ([n["reloj"]] if n["reloj"] else [])
    for r in d["relojes"]:
        refs += [r["puerto"]] + ([r["reset"]["puerto"]] if r["reset"] else [])
    for f in d["entradas"]:
        refs += f["partes"] + f["upartes"] + ([f["valido"]] if f.get("valido") else []) + \
            ([f["ultimo"]] if f.get("ultimo") else [])
    for f in d["salidas"]:
        refs += [f[k] for k in ("listo", "pide") if f.get(k)]
    for c in d["campos"].values():
        if c["acceso"] in ("rw", "pulso") and c.get("puerto"):
            refs.append(c["puerto"])
    refs += [c["puerto"] for c in d["conduits"] if c["dir"] == "input"]
    if nat:
        refs += [p for s_, p in nat["puertos"].items() if P[p][0] == "input"]
    bits = {}
    for ref in refs:
        base, hi, lo = trozo(ref)
        if base not in P:
            continue
        nuevos = set(range(P[base][1])) if hi is None else set(range(lo, hi + 1))
        if bits.get(base, set()) & nuevos and P[base][0] == "input":
            raise ErrorIP(f"{base}: dos ligaduras gobiernan los mismos bits")
        bits.setdefault(base, set()).update(nuevos)
    sueltas = [p for p, (di, w) in P.items() if di == "input" and bits.get(p, set()) != set(range(w))]
    if sueltas:
        raise ErrorIP(f"entradas del núcleo sin ligar (o solo en parte): {', '.join(sueltas)} "
                      "(registro, flujo, conduit o fijos)")
    d["relojes_nucleo"] = ({n["reloj"]: "clk"} if n["reloj"] else {}) | {r["puerto"]: f"clk_{r['nombre']}"
                                                                        for r in d["relojes"]}
    d["fifo"] = any(not f.get("listo") for f in d["salidas"]) or any(f.get("pide") for f in d["entradas"])
    propios = {f"{d['nombre']}_{x}" for x in ("ip", "axi", "avalon", "wb", "fifo", "desde_axi", "desde_avalon",
                                             "desde_wb", "hacia_axi", "hacia_avalon", "hacia_wb")}
    if n["modulo"] in propios:
        raise ErrorIP(f"nombre {d['nombre']!r}: el módulo {n['modulo']} del núcleo se llama como uno de la IP")
    d["prueba"] = y.get("prueba") or {}
    return d


# ---------------------------------------------------------------- utilidades de Verilog
def rng(w):
    return f"[{w - 1}:0] " if w > 1 else ""


def rv(e):
    """Rango de un ancho que puede ser un número o una expresión de parámetros expuestos."""
    e = str(e)
    if e.isdigit():
        return rng(int(e))
    return f"[({e})-1:0] "


def vnum(w, v):
    return f"{w}'d{v}" if v >= 0 else f"-{w}'sd{-v}"


def vpar(v):
    return f'"{v}"' if isinstance(v, str) else str(v)


def _negado(expr):
    """«~llena» → «~n_llena»; «tx_listo» → «n_tx_listo»."""
    return ("~" if expr.startswith("~") else "") + "n_" + expr.lstrip("~")


def cabecera_parametros(d, solo_expuestos=True):
    ps = [(k, v) for k, v in d["parametros"].items() if v["expone"] or not solo_expuestos]
    if not ps:
        return ""
    return "#(\n" + ",\n".join(f"    parameter {k} = {vpar(v['valor'])}" for k, v in ps) + "\n) "


def paso_parametros(d):
    ps = [k for k, v in d["parametros"].items() if v["expone"]]
    return ("#(" + ", ".join(f".{k}({k})" for k in ps) + ") ") if ps else ""


def _we(d, p):
    base, hi, lo = trozo(p)
    if hi is not None:
        return str(hi - lo + 1)
    return d["anchos"].get(p, str(d["puertos"][p][1]))


def _dom(f):
    """(reloj, reset) del dominio de un flujo dentro de <n>_ip."""
    r = f.get("reloj")
    return ("clk", "rst_nucleo") if not r else (f"clk_{r}", f"rst_{r}")


def _suma_e(*es):
    es = [str(e) for e in es if str(e) != "0"]
    if all(e.isdigit() for e in es):
        return str(sum(int(e) for e in es))
    return "+".join(f"({e})" for e in es)


# ---------------------------------------------------------------- <n>_ip.v: registros, flujos y núcleo
def rtl_ip(d):
    n, N = d["nombre"], d["nucleo"]
    nat = d["nativo"]
    iw = d["aw"] - 2
    P = d["puertos"]
    L = [f"// {GEN}",
         f"// {d['carpeta']}: la IP «{d['titulo']}» sin bus: " +
         ("el bus nativo del núcleo (nb_*), flujos e interrupción" if nat else
          "registros, flujos e interrupción") + " alrededor del",
         f"// núcleo {N['modulo']}. Los envoltorios {n}_axi, {n}_avalon y {n}_wb le ponen el bus.",
         "// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx." if not nat else
         f"// El bus nativo ({nat['bus']}) sale tal cual; los envoltorios de otro bus le ponen un puente.",
         f"module {n}_ip {cabecera_parametros(d)}("]
    pt = ["    input  wire          clk,",
          "    input  wire          rst,              // síncrono, alto"]
    for r in d["relojes"]:
        pt += [f"    input  wire          clk_{r['nombre']},", f"    input  wire          rst_{r['nombre']},"]
    if nat:
        for suf, p in nat["puertos"].items():
            di = P[p][0]
            pt.append(f"    {di:6} wire {rng(P[p][1]):9}nb_{suf},")
    else:
        pt += ["    input  wire          wr_en,",
               f"    input  wire {rng(iw):9}wr_idx,",
               "    input  wire [31:0]   wr_data,",
               "    input  wire [3:0]    wr_strb,",
               "    output reg           wr_err,",
               f"    input  wire {rng(iw):9}rd_idx,",
               "    output reg  [31:0]   rd_data,",
               "    output reg           rd_err,"]
    for f in d["entradas"]:
        s = f"s_{f['nombre']}"
        pt += [f"    input  wire          {s}_valid,", f"    output wire          {s}_ready,",
               f"    input  wire {rv(f['dw_e']):9}{s}_data,"]
        if f["tiene_last"]:
            pt.append(f"    input  wire          {s}_last,")
        if f["upartes"]:
            pt.append(f"    input  wire {rv(f['uw_e']):9}{s}_user,")
    for f in d["salidas"]:
        s = f"m_{f['nombre']}"
        pt += [f"    output wire          {s}_valid,", f"    input  wire          {s}_ready,",
               f"    output wire {rv(f['dw_e']):9}{s}_data,"]
        if f["tiene_last"]:
            pt.append(f"    output wire          {s}_last,")
        if f["upartes"]:
            pt.append(f"    output wire {rv(f['uw_e']):9}{s}_user,")
    for i in d["irqs"]:
        pt.append(f"    output wire          {i['nombre']},")
    for c in d["conduits"]:
        pt.append(f"    {c['dir']:6} wire {rv(_we(d, c['puerto'])):9}{c['nombre']},")
    pt[-1] = pt[-1].rstrip(",")
    L += pt + [");"]
    for k, v in d["parametros"].items():
        if not v["expone"]:
            L.append(f"    localparam {k} = {vpar(v['valor'])};")
    L.append("    // un hilo por puerto del núcleo")
    for p in P:
        if p not in d["relojes_nucleo"]:
            L.append(f"    wire {rv(_we(d, p))}n_{p};")
    if not nat:
        L += ["    // máscara de los bytes que se escriben",
              "    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};",
              "    wire [31:0] wm = wr_data & m;", "    // campos de los registros"]
        for r in d["registros"]:
            for c in r["campos"]:
                a, s, w = c["acceso"], c["senal"], c["ancho"]
                if a in ("rw", "w1c", "pulso"):
                    L.append(f"    reg  {rng(w)}{s};")
                elif a == "ro":
                    L.append(f"    wire {rng(w)}{s};")
                else:
                    val = c["valor"] if isinstance(c.get("valor"), str) else f"{w}'h{c['valor_num']:X}"
                    L.append(f"    localparam [{w - 1}:0] {s} = {val};")
    hab = d["campos"][N["habilita"]]["senal"] if N.get("habilita") else None
    L.append(f"    wire rst_nucleo = rst{' | ~' + hab if hab else ''};")
    for f in d["salidas"]:
        if not f.get("listo"):
            L.append(f"    wire [{f['fifo_aw']}:0] f_{f['nombre']}_ocupacion;")
            L.append(f"    wire f_{f['nombre']}_desborde;")
    for f in d["entradas"]:
        if f.get("pide"):
            L.append(f"    wire [{f['fifo_aw']}:0] f_{f['nombre']}_ocupacion;")
            L.append(f"    wire f_{f['nombre']}_subdesborde;")
        if f.get("credito"):
            L.append(f"    wire credito_{f['credito']};")
    if not nat:
        L += _banco_registros(d)
    else:
        L.append("    // ---- bus nativo: sale tal cual")
        for suf, p in nat["puertos"].items():
            L.append(f"    assign n_{p} = nb_{suf};" if P[p][0] == "input" else f"    assign nb_{suf} = n_{p};")
    for p, v in N["fijos"].items():
        L.append(f"    assign n_{p} = {P[p][1]}'d{v};")
    if N["reset"]:
        L.append(f"    assign n_{N['reset']['puerto']} = {'' if N['reset']['activo'] == 'alto' else '~'}rst_nucleo;")
    for r in d["relojes"]:
        if r["reset"]:
            L.append(f"    assign n_{r['reset']['puerto']} = {'' if r['reset']['activo'] == 'alto' else '~'}rst_{r['nombre']};")
    L += _flujos_rtl(d)
    for i in d["irqs"]:
        if i.get("puerto"):
            L.append(f"    assign {i['nombre']} = n_{i['puerto']};")
            continue
        t = [d["campos"][s]["senal"] + (f" & {d['campos'][i['habilita']]['senal']}" if i.get("habilita") else "")
             for s in i["fuente"]]
        L.append(f"    assign {i['nombre']} = {' | '.join(f'({x})' for x in t)};")
    for c in d["conduits"]:
        L.append(f"    assign {c['nombre']} = n_{c['puerto']};" if c["dir"] == "output" else
                 f"    assign n_{c['puerto']} = {c['nombre']};")
    ps = list(d["parametros"])
    inst = f"    {N['modulo']} " + (("#(" + ", ".join(f".{k}({k})" for k in ps) + ") ") if ps else "") + "nucleo ("
    if N["lenguaje"] == "vhdl" and ps:
        # el banco simula el netlist que da Vivado (funcsim), con los genéricos ya fijados
        L += ["", "`ifdef IP_FUNCSIM", f"    {N['modulo']} nucleo (", "`else", inst, "`endif"]
    else:
        L += ["", inst]
    con = [f"        .{p}({d['relojes_nucleo'].get(p, 'n_' + p)})" for p in P]
    L += [",\n".join(con), "    );", "endmodule", ""]
    return "\n".join(L)


def _interna(src):
    """«@x.desborde» → «f_x_desborde»; un puerto (o trozo) del núcleo → «n_…»."""
    return f"f_{src[1:].replace('.', '_')}" if src.startswith("@") else f"n_{src}"


def _fuentes_w1c(d):
    """Lo que pone a 1 cada w1c, ya en el dominio del bus: tal cual, en el flanco de bajada (baja) o, desde otro
    dominio de reloj, con un sincronizador de cambio (un pulso del otro dominio cambia un biestable; aquí, tres
    biestables y una o exclusiva; dos pulsos más cerca que tres ciclos de clk se cuentan como uno)."""
    L = []
    for c in d["campos"].values():
        if c["acceso"] != "w1c":
            continue
        s_, w = c["senal"], c["ancho"]
        src = _interna(c["pone"])
        r = c.get("reloj")
        clk, rst = (f"clk_{r}", f"rst_{r}") if r else ("clk", "rst")
        if c.get("baja"):
            L += [f"    reg {rng(w)}ant_{s_};", f"    always @(posedge {clk}) ant_{s_} <= {src};"]
            src = f"(ant_{s_} & ~{src})"
        if r:
            if w != 1:
                raise ErrorIP(f"{s_}: un w1c de otro dominio de reloj tiene que ser de un bit")
            L += [f"    reg t_{s_};", f"    always @(posedge {clk}) if ({rst}) t_{s_} <= 1'b0; "
                  f"else if ({src}) t_{s_} <= ~t_{s_};",
                  f"    reg [2:0] sy_{s_};", f"    always @(posedge clk) sy_{s_} <= {{sy_{s_}[1:0], t_{s_}}};",
                  f"    wire ps_{s_} = sy_{s_}[2] ^ sy_{s_}[1];"]
        else:
            L.append(f"    wire {rng(w)}ps_{s_} = {src};")
    return L


def _banco_registros(d):
    iw = d["aw"] - 2
    P = d["puertos"]
    L = ["", "    // ---- lo que pone a 1 los w1c, en el dominio del bus"] + _fuentes_w1c(d)
    L += ["", "    // ---- escritura", "    always @(posedge clk) begin", "        if (rst) begin"]
    for r in d["registros"]:
        for c in r["campos"]:
            if c["acceso"] in ("rw", "w1c", "pulso"):
                L.append(f"            {c['senal']} <= {c['ancho']}'d{c['reset'] if c['acceso'] != 'pulso' else 0};")
    L += ["        end else begin"]
    for c in d["campos"].values():
        if c["acceso"] == "pulso":
            L.append(f"            {c['senal']} <= {c['ancho']}'d0;")
    L += ["            if (wr_en) begin", "                case (wr_idx)"]
    for r in d["registros"]:
        cuerpo = []
        for c in r["campos"]:
            s, hi, lo = c["senal"], c["msb"], c["lsb"]
            b = f"[{hi}:{lo}]" if hi != lo else f"[{lo}]"
            if c["acceso"] == "rw":
                cuerpo.append(f"{s} <= ({s} & ~m{b}) | wm{b};")
            elif c["acceso"] == "pulso":
                cuerpo.append(f"{s} <= wm{b};")
        if cuerpo:
            L.append(f"                    {iw}'d{r['desp'] // 4}: begin   // {r['nombre']}")
            L += [f"                        {x}" for x in cuerpo]
            L.append("                    end")
    L += ["                    default: ;", "                endcase", "            end",
          "            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo"]
    for r in d["registros"]:
        for c in r["campos"]:
            if c["acceso"] == "w1c":
                src = f"ps_{c['senal']}"
                b = f"[{c['msb']}:{c['lsb']}]" if c["ancho"] > 1 else f"[{c['lsb']}]"
                L.append(f"            {c['senal']} <= ({c['senal']} & ~((wr_en && wr_idx == {iw}'d{r['desp'] // 4}) ? "
                         f"wm{b} : {c['ancho']}'d0)) | {src};")
    L += ["        end", "    end", "    always @(*) begin", "        case (wr_idx)"]
    L.append("            " + ", ".join(f"{iw}'d{r['desp'] // 4}" for r in d["registros"]) + ": wr_err = 1'b0;")
    L += ["            default: wr_err = 1'b1;", "        endcase", "    end", "",
          "    // ---- lectura", "    always @(*) begin", "        rd_err = 1'b0;", "        case (rd_idx)"]
    for r in d["registros"]:
        trozos, pos = [], 32
        for c in sorted(r["campos"], key=lambda c: -c["msb"]):
            if pos - 1 > c["msb"]:
                trozos.append(f"{pos - 1 - c['msb']}'d0")
            trozos.append(f"{c['ancho']}'d0" if c["acceso"] == "pulso" else c["senal"])
            pos = c["lsb"]
        if pos > 0:
            trozos.append(f"{pos}'d0")
        valor = trozos[0] if len(trozos) == 1 else "{" + ", ".join(trozos) + "}"
        L.append(f"            {iw}'d{r['desp'] // 4}: rd_data = {valor};   // {r['nombre']}")
    L += ["            default: begin", "                rd_data = 32'd0;", "                rd_err = 1'b1;",
          "            end", "        endcase", "    end", "", "    // ---- campos ↔ núcleo"]
    for c in d["campos"].values():
        src_dom = c.get("reloj")
        if c["acceso"] in ("rw", "pulso") and c.get("puerto"):
            if src_dom:   # al dominio del núcleo: dos biestables (niveles casi estáticos)
                w = rng(c["ancho"])
                L += [f"    reg {w}s1_{c['senal']}, s2_{c['senal']};",
                      f"    always @(posedge clk_{src_dom}) begin s1_{c['senal']} <= {c['senal']}; "
                      f"s2_{c['senal']} <= s1_{c['senal']}; end",
                      f"    assign n_{c['puerto']} = s2_{c['senal']};"]
            else:
                L.append(f"    assign n_{c['puerto']} = {c['senal']};")
        elif c["acceso"] == "ro":
            src = _interna(c["puerto"])
            if c.get("captura"):   # la IP guarda el valor cuando el núcleo lo da (y lo pone a 0 en el reset)
                clk_c, rst_c = (f"clk_{src_dom}", f"rst_{src_dom}") if src_dom else ("clk", "rst_nucleo")
                w = rng(c["ancho"])
                L += [f"    reg {w}cap_{c['senal']};", f"    always @(posedge {clk_c})",
                      f"        if ({rst_c}) cap_{c['senal']} <= {c['ancho']}'d0;",
                      f"        else if (n_{c['captura']}) cap_{c['senal']} <= {src};"]
                src = f"cap_{c['senal']}"
            if src_dom:   # al dominio del bus: dos biestables
                w = rng(c["ancho"])
                L += [f"    reg {w}s1_{c['senal']}, s2_{c['senal']};",
                      f"    always @(posedge clk) begin s1_{c['senal']} <= {src}; s2_{c['senal']} <= s1_{c['senal']}; end",
                      f"    assign {c['senal']} = s2_{c['senal']};"]
            else:
                L.append(f"    assign {c['senal']} = {src};")
    return L


def _flujos_rtl(d):
    n = d["nombre"]
    L = []
    credito = {f["credito"]: f for f in d["salidas"] if f.get("credito")}
    for f in d["entradas"]:
        s, nm = f"s_{f['nombre']}", f["nombre"]
        clk, rst = _dom(f)
        L.append(f"    // ---- flujo de entrada {nm}" + (f" (reloj {f['reloj']})" if f["reloj"] else ""))
        puerta = []   # lo que deja pasar una palabra, además del listo del núcleo
        if f["nombre"] in credito:
            puerta.append(f"credito_{nm}")
        if f.get("intervalo", 1) > 1:   # una palabra como mucho cada «intervalo» ciclos
            k = f["intervalo"]
            wk = max(1, (k - 1).bit_length())
            L += [f"    reg [{wk - 1}:0] espera_{nm};", f"    wire libre_{nm} = (espera_{nm} == {wk}'d0);",
                  f"    always @(posedge {clk})", f"        if ({rst}) espera_{nm} <= {wk}'d0;",
                  f"        else if ({s}_valid & {s}_ready) espera_{nm} <= {wk}'d{k - 1};",
                  f"        else if (!libre_{nm}) espera_{nm} <= espera_{nm} - {wk}'d1;"]
            puerta.append(f"libre_{nm}")
        datos_src = f"{s}_data"
        usr_src, last_src = f"{s}_user", f"{s}_last"
        if f.get("pide"):   # FIFO delante: el núcleo toma la palabra cuando la pide
            # con el reset del bus, no con «habilita»: lo que el software deja antes de arrancar el núcleo se queda
            rst = "rst" if not f.get("reloj") else rst
            aw = f["fifo_aw"]
            wf = _suma_e(f["dw_e"], f.get("uw_e", 0), 1 if f["tiene_last"] else 0)
            extra = ([last_src] if f["tiene_last"] else []) + ([usr_src] if f["upartes"] else [])
            L += [f"    wire {rv(wf)}g_{nm}_dout;", f"    wire g_{nm}_llena, g_{nm}_vacia;",
                  f"    {d['nombre']}_fifo #(.W({wf}), .AW({aw})) fifo_{nm} (",
                  f"        .clk({clk}), .rst({rst}), .push({s}_valid & {s}_ready), "
                  f".din({{{', '.join(extra + [f'{s}_data'])}}}), .full(g_{nm}_llena),",
                  f"        .pop(n_{f['pide']}), .dout(g_{nm}_dout), .empty(g_{nm}_vacia), .count(f_{nm}_ocupacion));",
                  f"    assign f_{nm}_subdesborde = n_{f['pide']} & g_{nm}_vacia;",
                  f"    assign {s}_ready = ~g_{nm}_llena{''.join(' & ' + x for x in puerta)};"]
            dw = f["dw_e"]
            datos_src = f"g_{nm}_dout"
            if f["upartes"]:
                L.append(f"    wire {rv(f['uw_e'])}u_{nm} = " +
                         (f"g_{nm}_dout[{_suma_e(dw, f['uw_e'])}-1:{dw}];" if f["uw_e"] != "1" else f"g_{nm}_dout[{dw}];"))
                usr_src = f"u_{nm}"
            if f["tiene_last"]:
                last_src = f"g_{nm}_dout[{_suma_e(dw, f.get('uw_e', 0))}]"
        elif f.get("valido_previo"):   # el listo del núcleo depende de su valido (ap_ctrl_hs de Vitis HLS)
            pas = " & ".join(puerta) or "1'b1"
            L += [f"    assign n_{f['valido']} = {s}_valid & {pas};",
                  f"    assign {s}_ready = {f.get('listo_v', chr(49) + chr(39) + 'b1')} & {pas};"]
        else:
            listo = ([f"({f['listo_v']})"] if f.get("listo_v") else []) + puerta
            L.append(f"    assign {s}_ready = {' & '.join(listo) or chr(49) + chr(39) + 'b1'};")
            L.append(f"    assign n_{f['valido']} = {s}_valid & {s}_ready;")
        pos = 0
        for p in f["partes"]:
            e = _we(d, p)
            if len(f["partes"]) == 1 and e == "1" and f["dw_e"] == "8":
                L.append(f"    assign n_{p} = {datos_src}[0];")
            elif e.isdigit():
                w = int(e)
                L.append(f"    assign n_{p} = {datos_src}[{pos + w - 1}:{pos}];" if w > 1 else
                         f"    assign n_{p} = {datos_src}[{pos}];")
                pos += f.get("carril") or w
            else:
                L.append(f"    assign n_{p} = {datos_src}[({e})-1:0];")
        if f.get("ultimo"):
            L.append(f"    assign n_{f['ultimo']} = {last_src};")
        pos = 0
        for p in f["upartes"]:
            e = _we(d, p)
            if e.isdigit():
                w = int(e)
                if len(f["upartes"]) == 1 and w == 1:
                    L.append(f"    assign n_{p} = {usr_src};")
                else:
                    L.append(f"    assign n_{p} = {usr_src}[{pos + w - 1}:{pos}];" if w > 1 else
                             f"    assign n_{p} = {usr_src}[{pos}];")
                pos += w
            else:
                L.append(f"    assign n_{p} = {usr_src};")
    for f in d["salidas"]:
        s, nm = f"m_{f['nombre']}", f["nombre"]
        clk, rst = _dom(f)
        partes = f["partes"]
        def carril(p):
            C, w = f.get("carril"), int(_we(d, p))
            if not C or C == w:
                return f"n_{p}"
            ext = f"{{{C - w}{{n_{p}[{w - 1}]}}}}" if f.get("signo") and w > 1 else f"{C - w}'d0"
            return f"{{{ext}, n_{p}}}"
        dato = f"n_{partes[0]}" if len(partes) == 1 and not f.get("carril") else \
            "{" + ", ".join(carril(p) for p in reversed(partes)) + "}"
        L.append(f"    // ---- flujo de salida {nm}" + (f" (reloj {f['reloj']})" if f["reloj"] else ""))
        uno = len(partes) == 1 and not f.get("carril")
        L.append(f"    wire {'signed ' if f.get('signo') and uno else ''}{rv(f['ancho_e'])}e_{nm} = {dato};")
        L.append(f"    wire {rv(f['dw_e'])}d_{nm} = " + ("$signed(e_" + nm + ");" if f.get("signo") and uno
                                                     else f"e_{nm};"))
        usr = None
        if f["upartes"]:
            usr = f"n_{f['upartes'][0]}" if len(f["upartes"]) == 1 else \
                "{" + ", ".join(f"n_{p}" for p in reversed(f["upartes"])) + "}"
        empuja = f"n_{f['valido']}" + (f" & {s}_ready" if f.get("listo") else "")
        if f["cada"]:
            L += [f"    // tlast cada {f['cada']} palabras, contadas desde el reset",
                  f"    reg [31:0] cuenta_{nm};", f"    wire ult_{nm} = (cuenta_{nm} == ({f['cada']}) - 1);",
                  f"    always @(posedge {clk})", f"        if ({rst}) cuenta_{nm} <= 32'd0;",
                  f"        else if ({empuja}) cuenta_{nm} <= ult_{nm} ? 32'd0 : cuenta_{nm} + 32'd1;"]
            ult = f"ult_{nm}"
        else:
            ult = f"n_{f['ultimo']}" if f.get("ultimo") else None
        if f.get("listo"):
            L += [f"    assign {s}_valid = n_{f['valido']};", f"    assign n_{f['listo']} = {s}_ready;",
                  f"    assign {s}_data = d_{nm};"]
            if ult:
                L.append(f"    assign {s}_last = {ult};")
            if usr:
                L.append(f"    assign {s}_user = {usr};")
            continue
        aw, D = f["fifo_aw"], f["fifo"]
        extra = ([ult] if ult else []) + ([usr] if usr else [])
        wf = _suma_e(f["dw_e"], f.get("uw_e", 0), 1 if ult else 0)
        L += [f"    wire {rv(wf)}f_{nm}_din = {{{', '.join(extra + [f'd_{nm}'])}}};",
              f"    wire {rv(wf)}f_{nm}_dout;", f"    wire f_{nm}_llena, f_{nm}_vacia;",
              f"    assign f_{nm}_desborde = n_{f['valido']} & f_{nm}_llena;",
              f"    {n}_fifo #(.W({wf}), .AW({aw})) fifo_{nm} (",
              f"        .clk({clk}), .rst({rst}), .push(n_{f['valido']}), .din(f_{nm}_din), .full(f_{nm}_llena),",
              f"        .pop({s}_ready), .dout(f_{nm}_dout), .empty(f_{nm}_vacia), .count(f_{nm}_ocupacion));",
              f"    assign {s}_valid = ~f_{nm}_vacia;"]
        dw = f["dw_e"]
        L.append(f"    assign {s}_data = f_{nm}_dout[{dw if not dw.isdigit() else int(dw)}-1:0];" if not dw.isdigit()
                 else f"    assign {s}_data = f_{nm}_dout[{int(dw) - 1}:0];")
        if usr:
            L.append(f"    assign {s}_user = f_{nm}_dout[{dw}];" if f["uw_e"] == "1" else
                     f"    assign {s}_user = f_{nm}_dout[{_suma_e(dw, f['uw_e'])}-1:{dw}];")
        if ult:
            L.append(f"    assign {s}_last = f_{nm}_dout[{_suma_e(dw, f.get('uw_e', 0))}];")
        if f.get("pide"):
            lat = f["latencia"]
            L.append(f"    // se pide al núcleo solo si caben las {lat} respuestas en camino y esta")
            L.append(f"    assign n_{f['pide']} = ({{1'b0, f_{nm}_ocupacion}} + {aw + 2}'d{lat + 1}) <= {aw + 2}'d{D};")
        if f.get("credito"):
            e = f["credito"]
            M, Nn = f["rel"]
            if (M, Nn) == (1, 1):
                L += [f"    // crédito: cada palabra aceptada en {e} saldrá por {nm}; en camino + en el FIFO < {D}",
                      f"    reg  [{aw + 1}:0] vuelo_{nm};",
                      f"    assign credito_{e} = ({{1'b0, f_{nm}_ocupacion}} + vuelo_{nm}) < {aw + 2}'d{D};",
                      f"    always @(posedge {clk})",
                      f"        if ({rst}) vuelo_{nm} <= {aw + 2}'d0;",
                      f"        else vuelo_{nm} <= vuelo_{nm} + (s_{e}_valid & s_{e}_ready) - n_{f['valido']};"]
                continue
            kmax = -(-Nn // M)
            fb = max(1, M.bit_length())
            L += [f"    // crédito: cada {M} palabras aceptadas en {e} dan {Nn} en {nm}; en camino + en el FIFO "
                  f"+ las que da la siguiente ≤ {D}",
                  f"    reg  [{aw + 1}:0] vuelo_{nm};",
                  f"    reg  [{fb}:0] fase_{nm};",
                  f"    wire [{fb + 1}:0] suma_{nm} = fase_{nm} + {fb + 2}'d{Nn};",
                  f"    wire [{fb + 1}:0] k_{nm} = suma_{nm} / {fb + 2}'d{M};",
                  f"    wire entra_{nm} = s_{e}_valid & s_{e}_ready;",
                  f"    assign credito_{e} = ({{1'b0, f_{nm}_ocupacion}} + vuelo_{nm} + {aw + 2}'d{kmax}) <= {aw + 2}'d{D};",
                  f"    always @(posedge {clk})",
                  f"        if ({rst}) begin",
                  f"            vuelo_{nm} <= {aw + 2}'d0;",
                  f"            fase_{nm} <= {fb + 1}'d0;",
                  "        end else begin",
                  f"            vuelo_{nm} <= vuelo_{nm} + (entra_{nm} ? k_{nm} : {fb + 2}'d0) - n_{f['valido']};",
                  f"            if (entra_{nm}) fase_{nm} <= suma_{nm} - k_{nm} * {fb + 2}'d{M};",
                  "        end"]
    return L


def rtl_fifo(d):
    n = d["nombre"]
    return f"""// {GEN}
// FIFO de primera palabra a la vista (FWFT): dout es la palabra más antigua mientras empty = 0.
// 2^AW palabras de W bits; punteros con un bit de vuelta; push con full y pop con empty se ignoran.
module {n}_fifo #(
    parameter W = 8,
    parameter AW = 4
) (
    input  wire          clk,
    input  wire          rst,
    input  wire          push,
    input  wire [W-1:0]  din,
    output wire          full,
    input  wire          pop,
    output wire [W-1:0]  dout,
    output wire          empty,
    output wire [AW:0]   count
);
    reg [W-1:0] mem [0:(1<<AW)-1];
    reg [AW:0]  pe, pl;
    wire e = push & ~full;
    wire l = pop & ~empty;
    assign count = pe - pl;
    assign empty = (pe == pl);
    assign full  = count[AW];
    assign dout  = mem[pl[AW-1:0]];
    always @(posedge clk) begin
        if (e)
            mem[pe[AW-1:0]] <= din;
        if (rst) begin
            pe <= 0;
            pl <= 0;
        end else begin
            pe <= pe + e;
            pl <= pl + l;
        end
    end
endmodule
"""


# ---------------------------------------------------------------- puentes entre buses (IP con bus nativo)
def rtl_puentes(d):
    """Petición y respuesta, de una en una: q_* (petición) y r_* (respuesta). desde_<bus>: esclavo del envoltorio →
    petición; hacia_<bus>: petición → maestro del bus nativo del núcleo."""
    n, nat = d["nombre"], d["nativo"]
    iw = d["aw"] - 2
    W = f"[{iw - 1}:0]" if iw > 1 else ""
    comun_q = (f"    output reg           q_val,\n    input  wire          q_listo,\n    output reg           q_esc,\n"
               f"    output reg  {W:9}q_adr,\n    output reg  [31:0]   q_dat,\n    output reg  [3:0]    q_sel,\n"
               "    input  wire          r_val,\n    input  wire [31:0]   r_dat,\n    input  wire          r_err")
    comun_r = (f"    input  wire          q_val,\n    output wire          q_listo,\n    input  wire          q_esc,\n"
               f"    input  wire {W:9}q_adr,\n    input  wire [31:0]   q_dat,\n    input  wire [3:0]    q_sel,\n"
               "    output reg           r_val,\n    output reg  [31:0]   r_dat,\n    output reg           r_err")
    out = [f"// {GEN}", f"// {d['carpeta']}: puentes entre el bus de cada envoltorio y el bus nativo del núcleo "
           f"({nat['bus']}). Una petición a la vez."]
    v = nat["variante"]
    if v != "axi":
        out.append(f"""
// AXI4-Lite esclavo → petición
module {n}_desde_axi (
    input  wire          clk,
    input  wire          rst,
    input  wire [{iw + 1}:0]    s_axi_awaddr,
    input  wire          s_axi_awvalid,
    output wire          s_axi_awready,
    input  wire [31:0]   s_axi_wdata,
    input  wire [3:0]    s_axi_wstrb,
    input  wire          s_axi_wvalid,
    output wire          s_axi_wready,
    output reg  [1:0]    s_axi_bresp,
    output reg           s_axi_bvalid,
    input  wire          s_axi_bready,
    input  wire [{iw + 1}:0]    s_axi_araddr,
    input  wire          s_axi_arvalid,
    output wire          s_axi_arready,
    output reg  [31:0]   s_axi_rdata,
    output reg  [1:0]    s_axi_rresp,
    output reg           s_axi_rvalid,
    input  wire          s_axi_rready,
{comun_q}
);
    localparam LIBRE = 2'd0, PIDE = 2'd1, ESPERA = 2'd2, RESP = 2'd3;
    reg [1:0] estado;
    reg aw_ok, w_ok;
    assign s_axi_awready = (estado == LIBRE) & ~aw_ok;
    assign s_axi_wready  = (estado == LIBRE) & ~w_ok;
    assign s_axi_arready = (estado == LIBRE) & ~aw_ok & ~w_ok & ~(s_axi_awvalid | s_axi_wvalid);
    always @(posedge clk) begin
        if (rst) begin
            estado <= LIBRE; aw_ok <= 1'b0; w_ok <= 1'b0; q_val <= 1'b0;
            s_axi_bvalid <= 1'b0; s_axi_rvalid <= 1'b0; s_axi_bresp <= 2'b00; s_axi_rresp <= 2'b00;
        end else case (estado)
            LIBRE: begin
                if (s_axi_awvalid & s_axi_awready) begin aw_ok <= 1'b1; q_adr <= s_axi_awaddr[{iw + 1}:2]; end
                if (s_axi_wvalid & s_axi_wready) begin w_ok <= 1'b1; q_dat <= s_axi_wdata; q_sel <= s_axi_wstrb; end
                if (aw_ok & w_ok) begin
                    q_val <= 1'b1; q_esc <= 1'b1; estado <= PIDE; aw_ok <= 1'b0; w_ok <= 1'b0;
                end else if (s_axi_arvalid & s_axi_arready) begin
                    q_val <= 1'b1; q_esc <= 1'b0; q_adr <= s_axi_araddr[{iw + 1}:2]; q_sel <= 4'hF; estado <= PIDE;
                end
            end
            PIDE: if (q_listo) begin q_val <= 1'b0; estado <= ESPERA; end
            ESPERA: if (r_val) begin
                estado <= RESP;
                if (q_esc) begin s_axi_bvalid <= 1'b1; s_axi_bresp <= r_err ? 2'b10 : 2'b00; end
                else begin s_axi_rvalid <= 1'b1; s_axi_rdata <= r_dat; s_axi_rresp <= r_err ? 2'b10 : 2'b00; end
            end
            RESP: begin
                if (s_axi_bvalid & s_axi_bready) begin s_axi_bvalid <= 1'b0; estado <= LIBRE; end
                if (s_axi_rvalid & s_axi_rready) begin s_axi_rvalid <= 1'b0; estado <= LIBRE; end
            end
        endcase
    end
endmodule""")
    if v != "avalon":
        out.append(f"""
// Avalon-MM agente (waitrequest; el dato vale cuando baja) → petición
module {n}_desde_avalon (
    input  wire          clk,
    input  wire          rst,
    input  wire {W:9}avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    output wire          avs_waitrequest,
{comun_q}
);
    reg pend, hecho;
    assign avs_waitrequest = ~hecho;
    always @(posedge clk) begin
        if (rst) begin
            pend <= 1'b0; hecho <= 1'b0; q_val <= 1'b0;
        end else begin
            hecho <= 1'b0;
            if (!pend && !hecho && (avs_read | avs_write)) begin
                pend <= 1'b1; q_val <= 1'b1; q_esc <= avs_write; q_adr <= avs_address;
                q_dat <= avs_writedata; q_sel <= avs_byteenable;
            end else if (pend) begin
                if (q_listo) q_val <= 1'b0;
                if (!q_val && r_val) begin
                    pend <= 1'b0; hecho <= 1'b1; avs_readdata <= r_dat;
                end
            end
        end
    end
endmodule""")
    if v != "wb":
        out.append(f"""
// Wishbone esclavo → petición
module {n}_desde_wb (
    input  wire          clk,
    input  wire          rst,
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire {W:9}wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
{comun_q}
);
    reg pend;
    always @(posedge clk) begin
        if (rst) begin
            pend <= 1'b0; q_val <= 1'b0; wb_ack_o <= 1'b0; wb_err_o <= 1'b0;
        end else begin
            wb_ack_o <= 1'b0; wb_err_o <= 1'b0;
            if (!pend && wb_cyc_i && wb_stb_i && !wb_ack_o && !wb_err_o) begin
                pend <= 1'b1; q_val <= 1'b1; q_esc <= wb_we_i; q_adr <= wb_adr_i; q_dat <= wb_dat_i; q_sel <= wb_sel_i;
            end else if (pend) begin
                if (q_listo) q_val <= 1'b0;
                if (!q_val && r_val) begin
                    pend <= 1'b0; wb_dat_o <= r_dat; wb_ack_o <= ~r_err; wb_err_o <= r_err;
                end
            end
        end
    end
endmodule""")
    P = d["puertos"]
    np_ = nat["puertos"]
    if v == "axi":
        aw = d["aw"]
        out.append(f"""
// petición → AXI4-Lite maestro (el bus nativo del núcleo)
module {n}_hacia_axi (
    input  wire          clk,
    input  wire          rst,
{comun_r},
    output reg  [{aw - 1}:0]    m_awaddr,
    output reg           m_awvalid,
    input  wire          m_awready,
    output reg  [31:0]   m_wdata,
    output reg  [3:0]    m_wstrb,
    output reg           m_wvalid,
    input  wire          m_wready,
    input  wire [1:0]    m_bresp,
    input  wire          m_bvalid,
    output reg           m_bready,
    output reg  [{aw - 1}:0]    m_araddr,
    output reg           m_arvalid,
    input  wire          m_arready,
    input  wire [31:0]   m_rdata,
    input  wire [1:0]    m_rresp,
    input  wire          m_rvalid,
    output reg           m_rready
);
    reg ocupado;
    assign q_listo = ~ocupado;
    always @(posedge clk) begin
        if (rst) begin
            ocupado <= 1'b0; r_val <= 1'b0; m_awvalid <= 1'b0; m_wvalid <= 1'b0; m_bready <= 1'b0;
            m_arvalid <= 1'b0; m_rready <= 1'b0;
        end else begin
            r_val <= 1'b0;
            if (!ocupado && q_val) begin
                ocupado <= 1'b1;
                if (q_esc) begin
                    m_awaddr <= {{q_adr, 2'b00}}; m_awvalid <= 1'b1; m_wdata <= q_dat; m_wstrb <= q_sel;
                    m_wvalid <= 1'b1; m_bready <= 1'b1;
                end else begin
                    m_araddr <= {{q_adr, 2'b00}}; m_arvalid <= 1'b1; m_rready <= 1'b1;
                end
            end
            if (m_awvalid & m_awready) m_awvalid <= 1'b0;
            if (m_wvalid & m_wready) m_wvalid <= 1'b0;
            if (m_arvalid & m_arready) m_arvalid <= 1'b0;
            if (m_bready & m_bvalid) begin
                m_bready <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_err <= m_bresp[1]; r_dat <= 32'd0;
            end
            if (m_rready & m_rvalid) begin
                m_rready <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_err <= m_rresp[1]; r_dat <= m_rdata;
            end
        end
    end
endmodule""")
    elif v == "avalon":
        lat = nat.get("latencia_lectura", 0)
        datovalido = "readdatavalid" in np_
        out.append(f"""
// petición → Avalon-MM maestro (el bus nativo del núcleo){'' if datovalido else f'; lectura con latencia fija {lat}'}
module {n}_hacia_avalon (
    input  wire          clk,
    input  wire          rst,
{comun_r},
    output reg  {W:9}m_address,
    output reg           m_read,
    output reg           m_write,
    output reg  [31:0]   m_writedata,
    output reg  [3:0]    m_byteenable,
    input  wire [31:0]   m_readdata,
    input  wire          m_waitrequest,
    input  wire          m_readdatavalid
);
    reg ocupado, leyendo;
    reg [3:0] faltan;
    assign q_listo = ~ocupado;
    wire acepta = (m_read | m_write) & ~m_waitrequest;
    always @(posedge clk) begin
        if (rst) begin
            ocupado <= 1'b0; leyendo <= 1'b0; r_val <= 1'b0; m_read <= 1'b0; m_write <= 1'b0; r_err <= 1'b0;
        end else begin
            r_val <= 1'b0;
            if (!ocupado && q_val) begin
                ocupado <= 1'b1; m_address <= q_adr; m_writedata <= q_dat; m_byteenable <= q_sel;
                m_read <= ~q_esc; m_write <= q_esc;
            end
            if (acepta) begin
                m_read <= 1'b0; m_write <= 1'b0;
                if (m_write) begin ocupado <= 1'b0; r_val <= 1'b1; r_dat <= 32'd0; end
                else begin leyendo <= 1'b1; faltan <= 4'd{max(lat - 1, 0)}; end
            end
            if (leyendo) begin
{"                if (m_readdatavalid) begin leyendo <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_dat <= m_readdata; end" if datovalido else
 "                if (faltan == 4'd0) begin leyendo <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_dat <= m_readdata; end"
 + chr(10) + "                else faltan <= faltan - 4'd1;"}
            end
        end
    end
endmodule""")
        if lat == 0 and not datovalido:
            raise ErrorIP("nativo avalon sin readdatavalid: latencia_lectura ≥ 1 (0 no está hecho)")
    else:
        out.append(f"""
// petición → Wishbone maestro (el bus nativo del núcleo)
module {n}_hacia_wb (
    input  wire          clk,
    input  wire          rst,
{comun_r},
    output reg           m_cyc,
    output reg           m_stb,
    output reg           m_we,
    output reg  {W:9}m_adr,
    output reg  [3:0]    m_sel,
    output reg  [31:0]   m_dat_w,
    input  wire [31:0]   m_dat_r,
    input  wire          m_ack,
    input  wire          m_err
);
    assign q_listo = ~m_cyc;
    always @(posedge clk) begin
        if (rst) begin
            m_cyc <= 1'b0; m_stb <= 1'b0; r_val <= 1'b0; r_err <= 1'b0;
        end else begin
            r_val <= 1'b0;
            if (!m_cyc && q_val) begin
                m_cyc <= 1'b1; m_stb <= 1'b1; m_we <= q_esc; m_adr <= q_adr; m_sel <= q_sel; m_dat_w <= q_dat;
            end else if (m_cyc && (m_ack || m_err)) begin
                m_cyc <= 1'b0; m_stb <= 1'b0; r_val <= 1'b1; r_dat <= m_dat_r; r_err <= m_err;
            end
        end
    end
endmodule""")
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------- envoltorios
def nombres_axi(d):
    def s(f):
        b = f"s_axis_{f}"
        return {"valid": b + "_tvalid", "ready": b + "_tready", "data": b + "_tdata", "last": b + "_tlast",
                "user": b + "_tuser"}

    def m(f):
        b = f"m_axis_{f}"
        return {"valid": b + "_tvalid", "ready": b + "_tready", "data": b + "_tdata", "last": b + "_tlast",
                "user": b + "_tuser"}
    return {"s": s, "m": m, "irq": lambda i: i, "conduit": lambda c: c, "clk": "aclk", "rst": "aresetn",
            "rclk": lambda r: r, "rrst": lambda r: f"{r}_aresetn", "bajo": True}


def nombres_avalon(d):
    def s(f):
        b = f"asi_{f}"
        return {"valid": b + "_valid", "ready": b + "_ready", "data": b + "_data", "last": b + "_endofpacket",
                "user": b + "_channel", "first": b + "_startofpacket"}

    def m(f):
        b = f"aso_{f}"
        return {"valid": b + "_valid", "ready": b + "_ready", "data": b + "_data", "last": b + "_endofpacket",
                "user": b + "_channel", "first": b + "_startofpacket"}
    return {"s": s, "m": m, "irq": lambda i: f"ins_{i}_irq", "conduit": lambda c: f"coe_{c}", "clk": "clk",
            "rst": "reset", "rclk": lambda r: r, "rrst": lambda r: f"{r}_reset", "bajo": False}


def nombres_wb(d):
    def s(f):
        b = f"sink_{f}"
        return {"valid": b + "_valid", "ready": b + "_ready", "data": b + "_data", "last": b + "_last",
                "user": b + "_user", "first": b + "_first"}

    def m(f):
        b = f"source_{f}"
        return {"valid": b + "_valid", "ready": b + "_ready", "data": b + "_data", "last": b + "_last",
                "user": b + "_user", "first": b + "_first"}
    return {"s": s, "m": m, "irq": lambda i: i, "conduit": lambda c: c, "clk": "clk", "rst": "rst",
            "rclk": lambda r: r, "rrst": lambda r: f"{r}_rst", "bajo": False}


NOMBRES = {"axi": nombres_axi, "avalon": nombres_avalon, "wb": nombres_wb}
PREFIJO_BUS = {"axi": "s_axi_", "avalon": "avs_", "wb": "wb_"}


def bus_puertos(d, v):
    """[(puerto, dirección, ancho)] de la parte de bus del envoltorio v."""
    aw, iw = d["aw"], d["aw"] - 2
    nat = d["nativo"]
    if nat and nat["variante"] == v:   # el bus del núcleo, tal cual
        return [(PREFIJO_BUS[v] + suf, d["puertos"][p][0], d["puertos"][p][1]) for suf, p in nat["puertos"].items()]
    if v == "axi":
        return [(f"s_axi_{f}", di, w) for f, di, w in (
            ("awaddr", "input", aw), ("awvalid", "input", 1), ("awready", "output", 1), ("wdata", "input", 32),
            ("wstrb", "input", 4), ("wvalid", "input", 1), ("wready", "output", 1), ("bresp", "output", 2),
            ("bvalid", "output", 1), ("bready", "input", 1), ("araddr", "input", aw), ("arvalid", "input", 1),
            ("arready", "output", 1), ("rdata", "output", 32), ("rresp", "output", 2), ("rvalid", "output", 1),
            ("rready", "input", 1))]
    if v == "avalon":
        return [("avs_address", "input", iw), ("avs_read", "input", 1), ("avs_write", "input", 1),
                ("avs_writedata", "input", 32), ("avs_byteenable", "input", 4), ("avs_readdata", "output", 32)] + \
            ([("avs_waitrequest", "output", 1)] if nat else [])
    return [("wb_cyc_i", "input", 1), ("wb_stb_i", "input", 1), ("wb_we_i", "input", 1), ("wb_adr_i", "input", iw),
            ("wb_sel_i", "input", 4), ("wb_dat_i", "input", 32), ("wb_dat_o", "output", 32),
            ("wb_ack_o", "output", 1), ("wb_err_o", "output", 1)]


def avalon_perfil(d):
    """Cómo es el agente Avalon del envoltorio: waitrequest y latencia de lectura (para el banco y Platform Designer)."""
    nat = d["nativo"]
    if not nat:
        return {"espera": False, "latencia": 1, "datovalido": False}
    if nat["variante"] == "avalon":
        return {"espera": "waitrequest" in nat["puertos"], "latencia": nat.get("latencia_lectura", 0),
                "datovalido": "readdatavalid" in nat["puertos"]}
    return {"espera": True, "latencia": 0, "datovalido": False}


def _busif(d, reloj):
    """Interfaces asociadas a un reloj (None: el del bus)."""
    out = ["s_axi"] if reloj is None else []
    out += [f"s_axis_{f['nombre']}" for f in d["entradas"] if f["reloj"] == reloj]
    out += [f"m_axis_{f['nombre']}" for f in d["salidas"] if f["reloj"] == reloj]
    return out


def _cabecera(d, v):
    """Reloj y reset del bus, relojes de los otros dominios, el bus, flujos, irq y conduits del envoltorio v."""
    bn = NOMBRES[v](d)
    L = []
    if v == "axi":
        L += ['    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)',
              f'    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF {":".join(_busif(d, None))}, ASSOCIATED_RESET aresetn" *)']
    L.append(f"    input  wire          {bn['clk']},")
    if v == "axi":
        L += ['    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)',
              '    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)']
    L.append(f"    input  wire          {bn['rst']},{'' if v == 'axi' else '   // síncrono, alto'}")
    for r in d["relojes"]:
        rc, rr = bn["rclk"](r["nombre"]), bn["rrst"](r["nombre"])
        if v == "axi":
            bi = _busif(d, r["nombre"])
            L += [f'    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 {rc} CLK" *)',
                  f'    (* X_INTERFACE_PARAMETER = "{("ASSOCIATED_BUSIF " + ":".join(bi) + ", ") if bi else ""}'
                  f'ASSOCIATED_RESET {rr}" *)']
        L.append(f"    input  wire          {rc},")
        if v == "axi":
            L += [f'    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 {rr} RST" *)',
                  '    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)']
        L.append(f"    input  wire          {rr},")
    reg_axi = {"s_axi_bresp", "s_axi_bvalid", "s_axi_rdata", "s_axi_rresp", "s_axi_rvalid"}
    reg_otros = {"avs_readdata", "wb_dat_o", "wb_ack_o", "wb_err_o"}
    generado = not d["nativo"]
    for k, (p, di, w) in enumerate(bus_puertos(d, v)):
        if v == "axi":
            L.append(f'    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi {p[6:].upper()}" *)')
            if k == 0:
                prot = "AXI4" if d["nativo"] and d["nativo"]["bus"] == "axi4" and d["nativo"]["variante"] == v else "AXI4LITE"
                idw = d["puertos"][d["nativo"]["puertos"]["awid"]][1] if prot == "AXI4" and "awid" in d["nativo"]["puertos"] else 0
                L.append(f'    (* X_INTERFACE_PARAMETER = "PROTOCOL {prot}, DATA_WIDTH 32, ADDR_WIDTH {d["aw"]}'
                         + (f', ID_WIDTH {idw}' if idw else "") + '" *)')
        tipo = "reg " if generado and (p in reg_axi or p in reg_otros) else "wire"
        L.append(f"    {di:6} {tipo} {rng(w):9}{p},")
    for lado, lista in (("s", d["entradas"]), ("m", d["salidas"])):
        for f in lista:
            q = bn[lado](f["nombre"])
            ent = lado == "s"
            sen = [("TDATA", q["data"], f["dw_e"], ent), ("TVALID", q["valid"], "1", ent),
                   ("TREADY", q["ready"], "1", not ent)]
            if f["tiene_last"]:
                if v != "axi":
                    sen.append(("", q["first"], "1", ent))
                sen.append(("TLAST", q["last"], "1", ent))
            if f["upartes"]:
                sen.append(("TUSER", q["user"], f["uw_e"], ent))
            for k, (log, fis, w, entra) in enumerate(sen):
                if v == "axi":
                    L.append(f'    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 {lado}_axis_{f["nombre"]} {log}" *)')
                    if k == 0:
                        nb = f", TDATA_NUM_BYTES {f['dw'] // 8}" if f["dw_e"].isdigit() else ""
                        L.append(f'    (* X_INTERFACE_PARAMETER = "HAS_TLAST {int(f["tiene_last"])}{nb}" *)')
                L.append(f"    {'input ' if entra else 'output'} wire {rv(w):9}{fis},")
    for i in d["irqs"]:
        if v == "axi":
            L += [f'    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 {i["nombre"]} INTERRUPT" *)',
                  '    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)']
        L.append(f"    output wire          {bn['irq'](i['nombre'])},")
    for c in d["conduits"]:
        L.append(f"    {c['dir']:6} wire {rv(_we(d, c['puerto'])):9}{bn['conduit'](c['nombre'])},")
    L[-1] = L[-1].rstrip(",")
    return L


def _instancia_ip(d, v):
    """Instancia de <n>_ip: bus interno (wr_*, rd_*) o nativo (nb_*), relojes, flujos, irq y conduits."""
    bn = NOMBRES[v](d)
    nat = d["nativo"]
    con = [".clk(clk_i)", ".rst(rst_i)"]
    for r in d["relojes"]:
        rc, rr = bn["rclk"](r["nombre"]), bn["rrst"](r["nombre"])
        con += [f".clk_{r['nombre']}({rc})", f".rst_{r['nombre']}({'~' if bn['bajo'] else ''}{rr})"]
    if nat:
        con += [f".nb_{suf}(nb_{suf})" for suf in nat["puertos"]]
    else:
        con += [".wr_en(wr_en)", ".wr_idx(wr_idx)", ".wr_data(wr_data)", ".wr_strb(wr_strb)", ".wr_err(wr_err)",
                ".rd_idx(rd_idx)", ".rd_data(rd_data)", ".rd_err(rd_err)"]
    for lado, lista in (("s", d["entradas"]), ("m", d["salidas"])):
        for f in lista:
            q = bn[lado](f["nombre"])
            b = f".{lado}_{f['nombre']}"
            con += [f"{b}_valid({q['valid']})", f"{b}_ready({q['ready']})", f"{b}_data({q['data']})"]
            if f["tiene_last"]:
                con.append(f"{b}_last({q['last']})")
            if f["upartes"]:
                con.append(f"{b}_user({q['user']})")
    con += [f".{i['nombre']}({bn['irq'](i['nombre'])})" for i in d["irqs"]]
    con += [f".{c['nombre']}({bn['conduit'](c['nombre'])})" for c in d["conduits"]]
    L = [f"    {d['nombre']}_ip {paso_parametros(d)}ip ("]
    fila = "       "
    filas = []
    for k, x in enumerate(con):
        x += "," if k < len(con) - 1 else ""
        if len(fila) + len(x) > 100:
            filas.append(fila.rstrip())
            fila = "       "
        fila += " " + x
    filas.append(fila.rstrip())
    return L + filas + ["    );"]


def _decl_internas(iw):
    return ["    wire          wr_en, wr_err, rd_err;", f"    wire {rng(iw):9}wr_idx, rd_idx;",
            "    wire [31:0]   wr_data, rd_data;", "    wire [3:0]    wr_strb;"]


def _sop(d, v):
    """startofpacket (Avalon) / first (LiteX) de las salidas con tlast: la primera palabra tras un last."""
    if v == "axi":
        return []
    bn = NOMBRES[v](d)
    L = []
    for f in d["salidas"]:
        if f["tiene_last"]:
            q = bn["m"](f["nombre"])
            clk = "clk_i" if not f["reloj"] else bn["rclk"](f["reloj"])
            rst = "rst_i" if not f["reloj"] else bn["rrst"](f["reloj"])
            L += ["    // la primera palabra tras un último", f"    reg pr_{q['data']};",
                  f"    assign {q['first']} = pr_{q['data']};", f"    always @(posedge {clk})",
                  f"        if ({rst}) pr_{q['data']} <= 1'b1;",
                  f"        else if ({q['valid']} & {q['ready']}) pr_{q['data']} <= {q['last']};"]
    return L


def _cuerpo_generado(d, v):
    aw, iw = d["aw"], d["aw"] - 2
    if v == "axi":
        return ["    localparam OKAY = 2'b00, SLVERR = 2'b10;"] + _decl_internas(iw) + [
            "    // ---- escritura: AW y W en cualquier orden; con los dos, un ciclo de wr_en y la respuesta",
            "    reg aw_ok, w_ok;", f"    reg {rng(iw)}aw_reg;", "    reg [31:0] w_dato;", "    reg [3:0] w_strb;",
            "    assign s_axi_awready = ~aw_ok & ~s_axi_bvalid;",
            "    assign s_axi_wready  = ~w_ok  & ~s_axi_bvalid;",
            "    assign wr_en   = aw_ok & w_ok & ~s_axi_bvalid;",
            "    assign wr_idx  = aw_reg;", "    assign wr_data = w_dato;", "    assign wr_strb = w_strb;",
            "    always @(posedge aclk) begin",
            "        if (rst_i) begin",
            "            aw_ok <= 1'b0; w_ok <= 1'b0; s_axi_bvalid <= 1'b0; s_axi_bresp <= OKAY;",
            "        end else begin",
            "            if (s_axi_awvalid & s_axi_awready) begin",
            f"                aw_ok <= 1'b1; aw_reg <= s_axi_awaddr[{aw - 1}:2];",
            "            end",
            "            if (s_axi_wvalid & s_axi_wready) begin",
            "                w_ok <= 1'b1; w_dato <= s_axi_wdata; w_strb <= s_axi_wstrb;",
            "            end",
            "            if (wr_en) begin",
            "                aw_ok <= 1'b0; w_ok <= 1'b0;",
            "                s_axi_bvalid <= 1'b1; s_axi_bresp <= wr_err ? SLVERR : OKAY;",
            "            end else if (s_axi_bvalid & s_axi_bready) begin",
            "                s_axi_bvalid <= 1'b0;",
            "            end",
            "        end",
            "    end",
            "    // ---- lectura: AR se acepta si R está libre; el dato, registrado",
            "    assign s_axi_arready = ~s_axi_rvalid;",
            f"    assign rd_idx = s_axi_araddr[{aw - 1}:2];",
            "    always @(posedge aclk) begin",
            "        if (rst_i) begin",
            "            s_axi_rvalid <= 1'b0; s_axi_rdata <= 32'd0; s_axi_rresp <= OKAY;",
            "        end else if (s_axi_arvalid & s_axi_arready) begin",
            "            s_axi_rvalid <= 1'b1; s_axi_rdata <= rd_data; s_axi_rresp <= rd_err ? SLVERR : OKAY;",
            "        end else if (s_axi_rready) begin",
            "            s_axi_rvalid <= 1'b0;",
            "        end",
            "    end"]
    if v == "avalon":
        return _decl_internas(iw) + [
            "    assign wr_en = avs_write;", "    assign wr_idx = avs_address;", "    assign wr_data = avs_writedata;",
            "    assign wr_strb = avs_byteenable;", "    assign rd_idx = avs_address;",
            "    // fuera del mapa: se lee 0 y la escritura no hace nada (sin señal response)",
            "    always @(posedge clk)", "        if (avs_read) avs_readdata <= rd_data;"]
    return _decl_internas(iw) + [
        "    wire acceso = wb_cyc_i & wb_stb_i & ~wb_ack_o & ~wb_err_o;",
        "    assign wr_en = acceso & wb_we_i;", "    assign wr_idx = wb_adr_i;", "    assign wr_data = wb_dat_i;",
        "    assign wr_strb = wb_sel_i;", "    assign rd_idx = wb_adr_i;",
        "    always @(posedge clk) begin",
        "        if (rst_i) begin",
        "            wb_ack_o <= 1'b0; wb_err_o <= 1'b0; wb_dat_o <= 32'd0;",
        "        end else begin",
        "            wb_ack_o <= acceso & ~(wb_we_i ? wr_err : rd_err);",
        "            wb_err_o <= acceso & (wb_we_i ? wr_err : rd_err);",
        "            if (acceso & ~wb_we_i) wb_dat_o <= rd_data;",
        "        end",
        "    end"]


def _cuerpo_nativo(d, v):
    """El bus del envoltorio hacia el bus nativo del núcleo: directo, o desde_<v> + hacia_<nativo>."""
    n, nat = d["nombre"], d["nativo"]
    P = d["puertos"]
    np_ = nat["puertos"]
    iw = d["aw"] - 2
    L = [f"    wire {rng(P[p][1]):9}nb_{suf};" for suf, p in np_.items()]
    if nat["variante"] == v:
        L.append("    // el bus del envoltorio es el del núcleo")
        for suf, p in np_.items():
            L.append(f"    assign nb_{suf} = {PREFIJO_BUS[v]}{suf};" if P[p][0] == "input" else
                     f"    assign {PREFIJO_BUS[v]}{suf} = nb_{suf};")
        return L
    W = rng(iw)
    L += ["    // puente: el bus del envoltorio → petición → el bus nativo del núcleo",
          "    wire q_val, q_listo, q_esc, r_val, r_err;", f"    wire {W:9}q_adr;", "    wire [31:0] q_dat, r_dat;",
          "    wire [3:0] q_sel;"]
    qr = ".q_val(q_val), .q_listo(q_listo), .q_esc(q_esc), .q_adr(q_adr), .q_dat(q_dat), .q_sel(q_sel), " \
         ".r_val(r_val), .r_dat(r_dat), .r_err(r_err)"
    pf = PREFIJO_BUS[v]
    front = ", ".join(f".{p}({p})" for p, _, _ in bus_puertos(d, v))
    L += [f"    {n}_desde_{v} desde (.clk(clk_i), .rst(rst_i), {front},", f"        {qr});"]
    nv = nat["variante"]

    def nb(suf, defecto):
        return f"nb_{suf}" if suf in np_ else defecto
    if nv == "axi":
        m = {"awaddr": "m_awaddr", "awvalid": "m_awvalid", "awready": "m_awready", "wdata": "m_wdata",
             "wstrb": "m_wstrb", "wvalid": "m_wvalid", "wready": "m_wready", "bresp": "m_bresp", "bvalid": "m_bvalid",
             "bready": "m_bready", "araddr": "m_araddr", "arvalid": "m_arvalid", "arready": "m_arready",
             "rdata": "m_rdata", "rresp": "m_rresp", "rvalid": "m_rvalid", "rready": "m_rready"}
        L += [f"    {n}_hacia_axi hacia (.clk(clk_i), .rst(rst_i), {qr},",
              "        " + ", ".join(f".{mm}(nb_{suf})" for suf, mm in m.items()) + ");"]
        fijos = {"awprot": "3'd0", "arprot": "3'd0", "awid": "0", "arid": "0", "awlen": "8'd0", "arlen": "8'd0",
                 "awsize": "3'd2", "arsize": "3'd2", "awburst": "2'd1", "arburst": "2'd1", "awlock": "0",
                 "arlock": "0", "awcache": "4'd0", "arcache": "4'd0", "awqos": "4'd0", "arqos": "4'd0", "wlast": "1'b1"}
        for suf, v_ in fijos.items():   # AXI4 completo: transacciones de un dato de 32 bits, ID 0
            if suf in np_:
                L.append(f"    assign nb_{suf} = {v_};")
    elif nv == "avalon":
        L += ["    wire [3:0] be_nativo;", "    wire espera_nativa, dv_nativo;",
              f"    assign espera_nativa = {nb('waitrequest', chr(49) + chr(39) + 'b0')};",
              f"    assign dv_nativo = {nb('readdatavalid', chr(49) + chr(39) + 'b0')};",
              f"    {n}_hacia_avalon hacia (.clk(clk_i), .rst(rst_i), {qr},",
              "        .m_address(nb_address), .m_read(nb_read), .m_write(nb_write), .m_writedata(nb_writedata),",
              "        .m_byteenable(be_nativo), .m_readdata(nb_readdata), .m_waitrequest(espera_nativa),",
              "        .m_readdatavalid(dv_nativo));"]
        if "byteenable" in np_:
            L.append("    assign nb_byteenable = be_nativo;")
    else:
        L += ["    wire [3:0] sel_nativo;", "    wire err_nativo;",
              f"    assign err_nativo = {nb('err_o', chr(49) + chr(39) + 'b0')};",
              f"    {n}_hacia_wb hacia (.clk(clk_i), .rst(rst_i), {qr},",
              "        .m_cyc(nb_cyc_i), .m_stb(nb_stb_i), .m_we(nb_we_i), .m_adr(nb_adr_i), .m_sel(sel_nativo),",
              "        .m_dat_w(nb_dat_i), .m_dat_r(nb_dat_o), .m_ack(nb_ack_o), .m_err(err_nativo));"]
        if "sel_i" in np_:
            L.append("    assign nb_sel_i = sel_nativo;")
    return L


def rtl_envoltorio(d, v):
    n = d["nombre"]
    bn = NOMBRES[v](d)
    nat = d["nativo"]
    desc = {"axi": "AXI4-Lite (s_axi) y AXI4-Stream", "avalon": "Avalon-MM (avs) y Avalon-ST (asi entra, aso sale)",
            "wb": "Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale)"}[v]
    L = [f"// {GEN}", f"// {d['carpeta']}: «{d['titulo']}» con {desc}.",
         ("// El bus es el nativo del núcleo." if nat and nat["variante"] == v else
          f"// El núcleo tiene bus {nat['bus']}: puente en {n}_puente.v." if nat else
          {"axi": "// Los X_INTERFACE_* dejan que el empaquetador de Vivado infiera reloj, reset, interfaces e irq.",
           "avalon": "// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.",
           "wb": "// Wishbone con direcciones de palabra; ack o err un ciclo después."}[v]),
         f"module {n}_{v} {cabecera_parametros(d)}("] + _cabecera(d, v)
    L += [");", f"    wire clk_i = {bn['clk']};", f"    wire rst_i = {'~' if bn['bajo'] else ''}{bn['rst']};"]
    L += _cuerpo_nativo(d, v) if nat else _cuerpo_generado(d, v)
    L += _sop(d, v) + _instancia_ip(d, v) + ["endmodule", ""]
    return "\n".join(L)


def rtl_axi(d):
    return rtl_envoltorio(d, "axi")


def rtl_avalon(d):
    return rtl_envoltorio(d, "avalon")


def rtl_wb(d):
    return rtl_envoltorio(d, "wb")


# ---------------------------------------------------------------- C
def _id_const(d):
    r = next((r for r in d["registros"] if r["nombre"] == "ID" and r["campos"][0]["acceso"] == "const"), None)
    return r["campos"][0]["reset"] if r else None


def cabecera_c(d):
    n, N = d["nombre"], d["nombre"].upper()
    L = [f"/* {GEN} */", f"/* {d['carpeta']}: {d['titulo']}. Igual en cualquier procesador: solo cambia la base. */",
         f"#ifndef {N}_H", f"#define {N}_H", "#include <stdint.h>", "",
         f"#define {N}_TAMANO 0x{1 << d['aw']:02X}u"] + \
        ([f"#define {N}_ID 0x{_id_const(d):08X}u"] if _id_const(d) is not None else []) + [""]
    for r in d["registros"]:
        p = f"{N}_{r['nombre']}"
        L.append(f"/* {r['nombre']}: {r['descripcion']} */")
        L.append(f"#define {p}_OFS 0x{r['desp']:02X}u")
        rs = sum(c["reset"] << c["lsb"] for c in r["campos"])
        if rs:
            L.append(f"#define {p}_RESET 0x{rs:08X}u")
        for c in r["campos"]:
            if len(r["campos"]) == 1 and c["nombre"] == "VALOR" and c["ancho"] == 32:
                continue
            q = f"{p}_{c['nombre']}"
            L += [f"#define {q}_POS {c['lsb']}u", f"#define {q}_MSK 0x{((1 << c['ancho']) - 1) << c['lsb']:08X}u"]
        L.append("")
    L += ["/* acceso: base es la dirección del periférico para el procesador */",
          f"#define {N}_REG(base, ofs) \\", "    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))",
          f"#define {N}_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)",
          f"#define {N}_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)", "",
          f"/* 0 si en base hay un {n} de esta versión; -1 si no */",
          f"int {n}_comprueba(uintptr_t base);"]
    for r in d["registros"]:
        for c in r["campos"]:
            if r["nombre"] == "ID":
                continue
            f = f"{r['nombre']}_{c['nombre']}".lower()
            if c["acceso"] in ("rw", "ro", "w1c", "const"):
                L.append(f"uint32_t {n}_{f}(uintptr_t base);")
            if c["acceso"] == "rw":
                L.append(f"void {n}_pon_{f}(uintptr_t base, uint32_t v);")
            if c["acceso"] == "w1c":
                L.append(f"void {n}_borra_{f}(uintptr_t base);")
            if c["acceso"] == "pulso":
                L.append(f"void {n}_dispara_{f}(uintptr_t base);")
    L += ["", "#endif", ""]
    return "\n".join(L)


def fuente_c(d):
    n, N = d["nombre"], d["nombre"].upper()
    L = [f"/* {GEN} */", f'#include "{n}.h"', "",
         f"int {n}_comprueba(uintptr_t base)", "{",
         (f"    return {N}_REG(base, {N}_ID_OFS) == {N}_ID ? 0 : -1;" if _id_const(d) is not None else
          "    (void)base;\n    return 0;   /* el núcleo no tiene registro de identificación */"), "}"]
    for r in d["registros"]:
        if r["nombre"] == "ID":
            continue
        p = f"{N}_{r['nombre']}"
        for c in r["campos"]:
            f = f"{r['nombre']}_{c['nombre']}".lower()
            entero = len(r["campos"]) == 1 and c["nombre"] == "VALOR" and c["ancho"] == 32
            q = f"{p}_{c['nombre']}"
            if c["acceso"] in ("rw", "ro", "w1c", "const"):
                cuerpo = f"{N}_REG(base, {p}_OFS)" if entero else f"{N}_CAMPO({N}_REG(base, {p}_OFS), {q})"
                L += ["", f"uint32_t {n}_{f}(uintptr_t base)", "{", f"    return {cuerpo};", "}"]
            if c["acceso"] == "rw":
                otros = [x for x in r["campos"] if x["acceso"] == "w1c"]
                limpia = (" & ~(" + " | ".join(f"{p}_{x['nombre']}_MSK" for x in otros) + ")") if otros else ""
                if entero:
                    L += ["", f"void {n}_pon_{f}(uintptr_t base, uint32_t v)", "{", f"    {N}_REG(base, {p}_OFS) = v;", "}"]
                else:
                    L += ["", f"void {n}_pon_{f}(uintptr_t base, uint32_t v)", "{",
                          f"    uint32_t r = {N}_REG(base, {p}_OFS){limpia};   /* un w1c a 1 se borraría */",
                          f"    {N}_REG(base, {p}_OFS) = (r & ~{q}_MSK) | {N}_PON({q}, v);", "}"]
            if c["acceso"] == "w1c":
                L += ["", f"void {n}_borra_{f}(uintptr_t base)", "{",
                      f"    {N}_REG(base, {p}_OFS) = {q + '_MSK' if not entero else '0xFFFFFFFFu'};", "}"]
            if c["acceso"] == "pulso":
                L += ["", f"void {n}_dispara_{f}(uintptr_t base)", "{",
                      f"    {N}_REG(base, {p}_OFS) = {q + '_MSK' if not entero else '0xFFFFFFFFu'};", "}"]
    return "\n".join(L) + "\n"


# ---------------------------------------------------------------- documentación (para el maquetador y el símbolo)
NOMBRE_ACCESO = {"rw": "lectura y escritura", "ro": "solo lectura", "w1c": "escribir 1 borra",
                 "const": "constante", "pulso": "escribir 1 da un pulso"}


def interfaces(d, variante):
    """Interfaces de un envoltorio: [{nombre, tipo, modo, ancho, descripcion, reloj}]."""
    I = []
    iw = d["aw"] - 2
    bn = NOMBRES[variante](d)
    nat = d["nativo"]
    puente = f"; puente al bus {nat['bus']} del núcleo" if nat and nat["variante"] != variante else \
        ("; el bus nativo del núcleo" if nat else "")
    if variante == "axi":
        I += [{"nombre": "aclk", "tipo": "reloj", "modo": "entrada", "ancho": 1,
               "descripcion": "reloj del bus" + (" y del núcleo" if d["nucleo"]["reloj"] else "")},
              {"nombre": "aresetn", "tipo": "reset", "modo": "entrada", "ancho": 1,
               "descripcion": "reset síncrono, activo a nivel bajo"},
              {"nombre": "s_axi", "tipo": "AXI4" if nat and nat["bus"] == "axi4" else "AXI4-Lite", "modo": "esclavo", "ancho": 32,
               "descripcion": f"registros de control y estado: {1 << d['aw']} bytes, {d['aw']} bits de dirección{puente}"}]
        pre = ("s_axis_", "m_axis_", "AXI4-Stream")
    elif variante == "avalon":
        pf = avalon_perfil(d)
        lat = "waitrequest" if pf["espera"] else f"readLatency {pf['latencia']}"
        I += [{"nombre": "clk", "tipo": "reloj", "modo": "entrada", "ancho": 1, "descripcion": "reloj"},
              {"nombre": "reset", "tipo": "reset", "modo": "entrada", "ancho": 1, "descripcion": "síncrono, alto"},
              {"nombre": "avs", "tipo": "Avalon-MM", "modo": "agente", "ancho": 32,
               "descripcion": f"registros: {1 << iw} palabras, {lat}{puente}"}]
        pre = ("asi_", "aso_", "Avalon-ST")
    else:
        I += [{"nombre": "clk", "tipo": "reloj", "modo": "entrada", "ancho": 1, "descripcion": "reloj"},
              {"nombre": "rst", "tipo": "reset", "modo": "entrada", "ancho": 1, "descripcion": "síncrono, alto"},
              {"nombre": "wb", "tipo": "Wishbone B4", "modo": "esclavo", "ancho": 32,
               "descripcion": f"registros: {1 << iw} palabras{puente}"}]
        pre = ("sink_", "source_", "flujo LiteX")
    for r in d["relojes"]:
        I += [{"nombre": bn["rclk"](r["nombre"]), "tipo": "reloj", "modo": "entrada", "ancho": 1,
               "descripcion": f"reloj del dominio {r['nombre']} ({d['nucleo']['modulo']}.{r['puerto']})"},
              {"nombre": bn["rrst"](r["nombre"]), "tipo": "reset", "modo": "entrada", "ancho": 1,
               "descripcion": f"reset del dominio {r['nombre']}, activo a nivel {'bajo' if bn['bajo'] else 'alto'}"}]

    def extra(f):
        t = []
        if f["upartes"]:
            t.append(f"tuser {f['ancho_usuario']} bits ({'+'.join(f['upartes'])})")
        if f.get("cada"):
            t.append(f"tlast cada {f['cada']}" + (f" = {f['cada_num']}" if str(f["cada"]) != str(f["cada_num"]) else "")
                     + " palabras")
        elif f.get("ultimo"):
            t.append(f"tlast = {f['ultimo']}")
        if f["reloj"]:
            t.append(f"reloj {bn['rclk'](f['reloj'])}")
        return ("; " + "; ".join(t)) if t else ""
    nucleo = d["nucleo"]["modulo"]
    for f in d["entradas"]:
        I.append({"nombre": pre[0] + f["nombre"], "tipo": pre[2], "modo": "esclavo", "ancho": f["dw"],
                  "descripcion": f"datos que entran en {nucleo}.{'+'.join(f['partes'])} ({f['ancho']} bits"
                                 + (", con signo" if f.get("signo") else "") + ")"
                                 + ("" if f.get("listo") or any(s.get("credito") == f["nombre"] for s in d["salidas"])
                                    else "; el núcleo no frena: tready siempre a 1") + extra(f),
                  "tlast": f["tiene_last"], "reloj": f["reloj"]})
    for f in d["salidas"]:
        rel = f" ({f['rel'][0]}:{f['rel'][1]})" if f["rel"] != (1, 1) else ""
        modo = ("contrapresión del núcleo" if f.get("listo") else
                f"FIFO de {f['fifo']} palabras" + (f" y crédito sobre {f['credito']}{rel}" if f.get("credito") else ""))
        I.append({"nombre": pre[1] + f["nombre"], "tipo": pre[2], "modo": "maestro", "ancho": f["dw"],
                  "descripcion": f"datos de {nucleo}.{'+'.join(f['partes'])} ({f['ancho']} bits"
                                 + (", con signo" if f.get("signo") else "") + f"); {modo}" + extra(f),
                  "tlast": f["tiene_last"], "reloj": f["reloj"]})
    for i in d["irqs"]:
        if i.get("puerto"):
            desc = f"la da el núcleo ({nucleo}.{i['puerto']})"
        else:
            en = f", si {i['habilita']} = 1" if i.get("habilita") else ""
            desc = f"nivel alto mientras {' o '.join(i['fuente'])} = 1{en}"
        I.append({"nombre": bn["irq"](i["nombre"]), "tipo": "interrupción", "modo": "salida", "ancho": 1,
                  "descripcion": desc})
    for c in d["conduits"]:
        I.append({"nombre": bn["conduit"](c["nombre"]), "tipo": "conduit",
                  "modo": "salida" if c["dir"] == "output" else "entrada", "ancho": c["ancho"],
                  "descripcion": c.get("descripcion", "")})
    return I


def doc_json(d):
    regs = []
    for r in d["registros"]:
        regs.append({"nombre": r["nombre"], "desp": r["desp"], "descripcion": r["descripcion"],
                     "reset": sum(c["reset"] << c["lsb"] for c in r["campos"]),
                     "campos": [{"nombre": c["nombre"], "lsb": c["lsb"], "msb": c["msb"], "acceso": c["acceso"],
                                 "reset": c["reset"], "descripcion": c["descripcion"], "reloj": c.get("reloj"),
                                 "liga": c.get("puerto") or c.get("pone") or (str(c["valor"]) if "valor" in c else None),
                                 "expr": c["valor"] if c["acceso"] == "const" and isinstance(c.get("valor"), str) else None}
                                for c in r["campos"]]})
    nat = d["nativo"]
    claves_e = ("nombre", "partes", "valido", "listo", "ultimo", "upartes", "signo", "ancho", "ancho_e", "dw", "dw_e",
                "uw_e", "ancho_usuario", "reloj", "tiene_last", "carril", "pide", "intervalo", "valido_previo")
    claves_s = claves_e + ("pide", "latencia", "fifo", "credito", "rel", "cada", "cada_num")
    ids = [r for r in d["registros"] if r["nombre"] == "ID" and r["campos"][0]["acceso"] == "const"]
    return json.dumps({
        "formato": "ip-libro-2", "diseno": d["carpeta"], "nombre": d["nombre"], "titulo": d["titulo"],
        "version": d["version"], "id": f"0x{ids[0]['campos'][0]['reset']:08X}" if ids else None,
        "vlnv": d["vlnv"], "nucleo": d["nucleo"]["modulo"],
        "lenguaje": d["nucleo"]["lenguaje"], "ancho_direccion": d["aw"], "tamano": 1 << d["aw"],
        "parametros": d["parametros"], "anchos": d["anchos"],
        "relojes": [{"nombre": r["nombre"], "puerto": r["puerto"], "mhz": r["mhz"]} for r in d["relojes"]],
        "nativo": ({"bus": nat["bus"], "variante": nat["variante"], "error": bool(nat.get("error")),
                    "fuera_lee_cero": bool(nat.get("fuera_lee_cero"))} if nat else None),
        "hls": bool(d.get("hls")),
        "avalon": avalon_perfil(d),
        "wb_err": not nat or nat["variante"] != "wb" or "err_o" in nat["puertos"],
        "modulos": {"axi": f"{d['nombre']}_axi", "avalon": f"{d['nombre']}_avalon", "wb": f"{d['nombre']}_wb"},
        "interfaces": {v: interfaces(d, v) for v in VARIANTES},
        "registros": regs,
        "habilita": d["nucleo"].get("habilita"),
        "interrupciones": [{"nombre": i["nombre"], "fuente": i["fuente"], "habilita": i.get("habilita"),
                            "puerto": i.get("puerto")} for i in d["irqs"]],
        "flujos": {"entrada": [{k: f.get(k) for k in claves_e} for f in d["entradas"]],
                   "salida": [{k: f.get(k) for k in claves_s} for f in d["salidas"]]},
        "conduits": [{k: c.get(k) for k in ("nombre", "puerto", "dir", "ancho", "descripcion", "reposo")}
                     for c in d["conduits"]],
    }, ensure_ascii=False, indent=1) + "\n"


def doc_html(d):
    filas = []
    for r in d["registros"]:
        for k, c in enumerate(r["campos"]):
            bits = f"{c['msb']}:{c['lsb']}" if c["ancho"] > 1 else str(c["lsb"])
            cab = f"<td>0x{r['desp']:02X}</td><td>{r['nombre']}</td>" if k == 0 else "<td></td><td></td>"
            filas.append(f"<tr>{cab}<td>{c['nombre']}</td><td>{bits}</td><td>{NOMBRE_ACCESO[c['acceso']]}</td>"
                         f"<td>0x{c['reset']:X}</td><td>{c['descripcion']}</td></tr>")
    n = d["nombre"]
    return ("<!doctype html>\n" f"<!-- {GEN} -->\n"
            f'<html lang="es"><head><meta charset="utf-8"><title>{n}: mapa de registros</title></head><body>\n'
            f"<h1>{n}: mapa de registros</h1>\n<p>{d['titulo']}</p>\n"
            "<table border=\"1\"><tr><th>Desp.</th><th>Registro</th><th>Campo</th>"
            "<th>Bits</th><th>Acceso</th><th>Reset</th><th>Qué hace</th></tr>\n"
            + "\n".join(filas) + "\n</table></body></html>\n")


# ---------------------------------------------------------------- IP-XACT
IPX_ACCESO = {"rw": "read-write", "ro": "read-only", "w1c": "read-write", "const": "read-only", "pulso": "write-only"}


def ipxact(d):
    ns = "http://www.accellera.org/XMLSchema/IPXACT/1685-2014"
    aw = d["aw"]
    L = ['<?xml version="1.0" encoding="UTF-8"?>', f"<!-- {GEN} -->",
         f'<ipxact:component xmlns:ipxact="{ns}">',
         f"  <ipxact:vendor>{VENDOR}</ipxact:vendor>", f"  <ipxact:library>{LIBRERIA}</ipxact:library>",
         f"  <ipxact:name>{d['nombre']}_axi</ipxact:name>", f"  <ipxact:version>{d['version']}</ipxact:version>",
         "  <ipxact:busInterfaces>"]

    def bus(nombre, tipo, version, modo, mapa, senales):
        out = ["    <ipxact:busInterface>", f"      <ipxact:name>{nombre}</ipxact:name>",
               f'      <ipxact:busType vendor="amba.com" library="AMBA4" name="{tipo}" version="{version}"/>',
               "      <ipxact:abstractionTypes><ipxact:abstractionType>",
               f'        <ipxact:abstractionRef vendor="amba.com" library="AMBA4" name="{tipo}_rtl" version="{version}"/>',
               "        <ipxact:portMaps>"]
        for log, fis in senales:
            out += ["          <ipxact:portMap>",
                    f"            <ipxact:logicalPort><ipxact:name>{log}</ipxact:name></ipxact:logicalPort>",
                    f"            <ipxact:physicalPort><ipxact:name>{fis}</ipxact:name></ipxact:physicalPort>",
                    "          </ipxact:portMap>"]
        out += ["        </ipxact:portMaps>", "      </ipxact:abstractionType></ipxact:abstractionTypes>"]
        if modo == "slave" and mapa:
            out.append(f"      <ipxact:slave><ipxact:memoryMapRef memoryMapRef=\"{mapa}\"/></ipxact:slave>")
        else:
            out.append(f"      <ipxact:{modo}/>")
        out.append("    </ipxact:busInterface>")
        return out
    ax = ["AWADDR", "AWVALID", "AWREADY", "WDATA", "WSTRB", "WVALID", "WREADY", "BRESP", "BVALID", "BREADY",
          "ARADDR", "ARVALID", "ARREADY", "RDATA", "RRESP", "RVALID", "RREADY"]
    L += bus("s_axi", "AXI4-Lite", "r0p0_0", "slave", "s_axi", [(x, f"s_axi_{x.lower()}") for x in ax]
             + [("ACLK", "aclk"), ("ARESETn", "aresetn")])
    for lado, lista, modo in (("s", d["entradas"], "slave"), ("m", d["salidas"], "master")):
        for f in lista:
            b = f"{lado}_axis_{f['nombre']}"
            sen = [("TDATA", b + "_tdata"), ("TVALID", b + "_tvalid"), ("TREADY", b + "_tready")]
            sen += [("TLAST", b + "_tlast")] if f["tiene_last"] else []
            sen += [("TUSER", b + "_tuser")] if f["upartes"] else []
            L += bus(b, "AXI4Stream", "r0p0_1", modo, None, sen)
    L.append("  </ipxact:busInterfaces>")
    # mapa
    L += ["  <ipxact:memoryMaps>", "    <ipxact:memoryMap>", "      <ipxact:name>s_axi</ipxact:name>",
          "      <ipxact:addressBlock>", "        <ipxact:name>registros</ipxact:name>",
          "        <ipxact:baseAddress>0</ipxact:baseAddress>", f"        <ipxact:range>{1 << aw}</ipxact:range>",
          "        <ipxact:width>32</ipxact:width>"]
    for r in d["registros"]:
        L += ["        <ipxact:register>", f"          <ipxact:name>{r['nombre']}</ipxact:name>",
              f"          <ipxact:description>{_x(r['descripcion'])}</ipxact:description>",
              f"          <ipxact:addressOffset>'h{r['desp']:X}</ipxact:addressOffset>", "          <ipxact:size>32</ipxact:size>"]
        for c in r["campos"]:
            L += ["          <ipxact:field>", f"            <ipxact:name>{c['nombre']}</ipxact:name>",
                  f"            <ipxact:description>{_x(c['descripcion'])}</ipxact:description>",
                  f"            <ipxact:bitOffset>{c['lsb']}</ipxact:bitOffset>"]
            if c["acceso"] != "ro":
                L += ["            <ipxact:resets><ipxact:reset>",
                      f"              <ipxact:value>'h{c['reset']:X}</ipxact:value>",
                      "            </ipxact:reset></ipxact:resets>"]
            L.append(f"            <ipxact:bitWidth>{c['ancho']}</ipxact:bitWidth>")
            if c["acceso"] in ("ro", "w1c"):
                L.append("            <ipxact:volatile>true</ipxact:volatile>")
            L.append(f"            <ipxact:access>{IPX_ACCESO[c['acceso']]}</ipxact:access>")
            if c["acceso"] == "w1c":
                L.append("            <ipxact:modifiedWriteValue>oneToClear</ipxact:modifiedWriteValue>")
            if c["acceso"] == "pulso":
                L.append("            <ipxact:readAction>clear</ipxact:readAction>")
            L.append("          </ipxact:field>")
        L.append("        </ipxact:register>")
    L += ["      </ipxact:addressBlock>", "    </ipxact:memoryMap>", "  </ipxact:memoryMaps>"]
    # puertos del modelo
    L += ["  <ipxact:model>", "    <ipxact:ports>"]
    for p, di, w in puertos_envoltorio(d, "axi"):
        L += ["      <ipxact:port>", f"        <ipxact:name>{p}</ipxact:name>",
              f"        <ipxact:wire><ipxact:direction>{'in' if di == 'input' else 'out'}</ipxact:direction>"]
        if w > 1:
            L.append(f"          <ipxact:vectors><ipxact:vector><ipxact:left>{w - 1}</ipxact:left>"
                     "<ipxact:right>0</ipxact:right></ipxact:vector></ipxact:vectors>")
        L += ["        </ipxact:wire>", "      </ipxact:port>"]
    L += ["    </ipxact:ports>", "  </ipxact:model>"]
    ps = [(k, v) for k, v in d["parametros"].items() if v["expone"]]
    if ps:
        L.append("  <ipxact:parameters>")
        for k, v in ps:
            L += [f'    <ipxact:parameter parameterId="{k}" resolve="user" type="{"string" if isinstance(v["valor"], str) else "longint"}">',
                  f"      <ipxact:name>{k}</ipxact:name>", f"      <ipxact:value>{_x(str(v['valor']))}</ipxact:value>",
                  "    </ipxact:parameter>"]
        L.append("  </ipxact:parameters>")
    L += ["</ipxact:component>", ""]
    return "\n".join(L)


def _x(s):
    return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def puertos_envoltorio(d, variante):
    """[(puerto, dirección, ancho)] del envoltorio con los parámetros por defecto, en el orden del Verilog."""
    bn = NOMBRES[variante](d)
    out = [(bn["clk"], "input", 1), (bn["rst"], "input", 1)]
    for r in d["relojes"]:
        out += [(bn["rclk"](r["nombre"]), "input", 1), (bn["rrst"](r["nombre"]), "input", 1)]
    out += bus_puertos(d, variante)
    for lado, lista in (("s", d["entradas"]), ("m", d["salidas"])):
        for f in lista:
            q = bn[lado](f["nombre"])
            e, s_ = ("input", "output") if lado == "s" else ("output", "input")
            out += [(q["data"], e, f["dw"]), (q["valid"], e, 1), (q["ready"], s_, 1)]
            if f["tiene_last"]:
                if variante != "axi":
                    out.append((q["first"], e, 1))
                out.append((q["last"], e, 1))
            if f["upartes"]:
                out.append((q["user"], e, f["ancho_usuario"]))
    for i in d["irqs"]:
        out.append((bn["irq"](i["nombre"]), "output", 1))
    for c in d["conduits"]:
        out.append((bn["conduit"](c["nombre"]), c["dir"], c["ancho"]))
    return out


# ---------------------------------------------------------------- Vivado
def ficheros_rtl(d, v):
    """Ficheros de ip/rtl/ que lleva el envoltorio v (sin el núcleo)."""
    n = d["nombre"]
    f = [f"rtl/{n}_ip.v", f"rtl/{n}_{v}.v"] + ([f"rtl/{n}_fifo.v"] if d["fifo"] else [])
    if d["nativo"] and d["nativo"]["variante"] != v:
        f.append(f"rtl/{n}_puente.v")
    return f


def _tcl(texto):
    """Una cadena para Tcl entre llaves: sin llaves ni barras dentro, [ ] y $ no se sustituyen."""
    return "{" + str(texto).replace("{", "(").replace("}", ")").replace("\\", "/") + "}"


def tcl_empaqueta(d):
    n = d["nombre"]
    fich = ficheros_rtl(d, "axi")
    nucleo = [str(Path("..") / f) for f in d["nucleo"]["ficheros"]]
    datos = [str(Path("..") / f) for f in d["nucleo"]["datos"]]
    L = [f"# {GEN}",
         f"# {d['carpeta']}: empaqueta {n}_axi como IP de Vivado (component.xml).",
         "#   vivado -mode batch -source empaqueta.tcl -tclargs <carpeta del repositorio de IP>",
         "# Lo ejecuta herramientas/ip_vivado.py, que deja lo que sale en evidencia/NNx-ip.json.",
         "set_param general.maxThreads 4",
         "set aqui [file normalize [file join [file dirname [info script]] ..]]",
         "set ip_dir [file normalize [lindex $argv 0]]",
         "create_project -force empaqueta [file join $ip_dir .. empaqueta] -part xck26-sfvc784-2LV-c"]
    L.append("add_files -norecurse [list " + " ".join(f"[file join $aqui {f}]" for f in fich + nucleo) + "]")
    if d["nucleo"]["lenguaje"] == "vhdl":
        L.append("set_property file_type {VHDL 2008} [get_files *.vhd*]")
    if datos:
        L.append("add_files -norecurse [list " + " ".join(f"[file join $aqui {f}]" for f in datos) + "]")
        L.append("set_property file_type {Memory File} [get_files [list " +
                 " ".join(Path(f).name for f in datos) + "]]")
    L += [f"set_property top {n}_axi [current_fileset]", "update_compile_order -fileset sources_1",
          "ipx::package_project -root_dir $ip_dir -vendor " + VENDOR + " -library " + LIBRERIA +
          " -taxonomy /UserIP -import_files -set_current true",
          "set nucleo [ipx::current_core]", f"set_property name {n}_axi $nucleo",
          f"set_property version {d['version']} $nucleo",
          f'set_property display_name {_tcl(d["titulo"] + " (libro, " + d["clave"] + ")")} $nucleo',
          f'set_property description {_tcl(d["descripcion"])} $nucleo']
    for k, v in d["parametros"].items():
        if v["expone"]:
            L.append(f"catch {{set_property display_name {{{k}}} [ipx::get_user_parameters {k} -of_objects $nucleo]}}")
    L += ["# el mapa de registros, como en el ip.yaml",
          "set mm [ipx::add_memory_map s_axi $nucleo]",
          "set_property slave_memory_map_ref s_axi [ipx::get_bus_interfaces s_axi -of_objects $nucleo]",
          "set ab [ipx::add_address_block registros $mm]",
          # la ventana mínima de una IP en el editor de direcciones es de 4 KiB
          f"set_property range {max(4096, 1 << d['aw'])} $ab", "set_property width 32 $ab"]
    for r in d["registros"]:
        L += [f"set r [ipx::add_register {r['nombre']} $ab]", f"set_property address_offset 0x{r['desp']:02X} $r",
              "set_property size 32 $r"]
        for c in r["campos"]:
            L += [f"set c [ipx::add_field {c['nombre']} $r]", f"set_property bit_offset {c['lsb']} $c",
                  f"set_property bit_width {c['ancho']} $c", f"set_property access {IPX_ACCESO[c['acceso']]} $c"]
            if c["acceso"] == "w1c":
                L.append("set_property modified_write_value oneToClear $c")
    L += ["# el bloque reg0 que infiere el empaquetador sobra: el mapa es «registros»",
          "foreach b [ipx::get_address_blocks -of_objects $mm] {",
          "    if {[get_property NAME $b] ne \"registros\"} { ipx::remove_address_block [get_property NAME $b] $mm }",
          "}",
          "ipx::create_xgui_files $nucleo", "ipx::update_checksums $nucleo", "ipx::check_integrity $nucleo",
          "ipx::save_core $nucleo", 'puts "IP en $ip_dir: [get_property vlnv $nucleo]"', ""]
    return "\n".join(L)


def nombres_vivado(d):
    """Nombres de las interfaces de la celda en Vivado (los del envoltorio <n>_axi, o los de la IP de Vitis HLS)."""
    h = d.get("hls_nombres")
    if h:
        return h
    return {"vlnv": d["vlnv"], "s_axi": "s_axi", "aclk": "aclk", "aresetn": "aresetn",
            "flujo": {f["nombre"]: ("s" if f in d["entradas"] else "m") + f"_axis_{f['nombre']}"
                      for f in d["entradas"] + d["salidas"]},
            "irq": {i["nombre"]: i["nombre"] for i in d["irqs"]},
            "conduit": {c["nombre"]: c["nombre"] for c in d["conduits"]},
            "relojes": {r["nombre"]: (r["nombre"], f"{r['nombre']}_aresetn") for r in d["relojes"]}}


def tcl_bd(d):
    n = d["nombre"]
    nv = nombres_vivado(d)
    cel = f"{n}_0"
    L = [f"# {GEN}",
         f"# {d['carpeta']}: la IP en un diseño de bloques de la Kria KV260, para que Vivado lo valide:",
         "# PS (M_AXI_HPM0_FPD, pl_clk0 a 100 MHz) → SmartConnect → IP; reset del Processor System Reset;",
         "# otros dominios de reloj, de pl_clk1, pl_clk2…, cada uno con su reset; un flujo de entrada y uno de salida",
         "# del mismo ancho, en lazo por un axis_data_fifo; los demás y los conduits, a puertos externos;",
         "# interrupciones a pl_ps_irq0. Sin bitstream.",
         "#   vivado -mode batch -source kv260_bd.tcl -tclargs <repositorio de IP> <carpeta de salida>",
         "set_param general.maxThreads 4",
         "if {![info exists ip_dir]} { set ip_dir [file normalize [lindex $argv 0]] }",
         "if {![info exists sal]} { set sal [file normalize [lindex $argv 1]] }",
         f"create_project kv260_{n} $sal/proyecto -part xck26-sfvc784-2LV-c -force",
         "set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]",
         "set_property ip_repo_paths $ip_dir [current_project]", "update_ip_catalog", "create_bd_design kv260",
         "set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]",
         "apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset \"1\"} $ps",
         "set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \\",
         "    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} \\",
         f"    CONFIG.PSU__USE__IRQ0 {{{1 if d['irqs'] else 0}}} CONFIG.PSU__FPGA_PL0_ENABLE {{1}} \\"]
    ps_relojes = [r for r in d["relojes"] if r.get("fuente", "ps") == "ps"]
    mmcm = [r for r in d["relojes"] if r.get("fuente", "ps") == "mmcm"]
    for k, r in enumerate(ps_relojes, 1):
        L.append(f"    CONFIG.PSU__FPGA_PL{k}_ENABLE {{1}} CONFIG.PSU__CRL_APB__PL{k}_REF_CTRL__FREQMHZ {{{r['mhz']}}} \\")
    GP = {"S_AXI_HPC0_FPD": 0, "S_AXI_HPC1_FPD": 1, "S_AXI_HP0_FPD": 2, "S_AXI_HP1_FPD": 3, "S_AXI_HP2_FPD": 4,
          "S_AXI_HP3_FPD": 5}
    for ps_p in sorted(set((d.get("maestros_ps") or {}).values())):
        L.append(f"    CONFIG.PSU__USE__S_AXI_GP{GP[ps_p]} {{1}} CONFIG.PSU__SAXIGP{GP[ps_p]}__DATA_WIDTH {{128}} \\")
    L += ["    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps",
          f"create_bd_cell -type ip -vlnv {nv['vlnv']} {cel}",
          "apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \\",
          f"    Master {{/ps/M_AXI_HPM0_FPD}} Slave {{/{cel}/{nv['s_axi']}}} \\",
          "    Clk_master {/ps/pl_clk0 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \\",
          f"    intc_ip {{New AXI SmartConnect}} master_apm {{0}}}} [get_bd_intf_pins {cel}/{nv['s_axi']}]",
          "# reloj y reset que la automatización ha dado a la IP",
          f"set reloj() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins {cel}/{nv['aclk']}]] -filter {{DIR == O}}]",
          f"set rstn() [get_bd_pins -of_objects [get_bd_nets -of_objects [get_bd_pins {cel}/{nv['aresetn']}]] -filter {{DIR == O}}]"]
    if mmcm:   # relojes que no da el PS (300 y 600 MHz de la DPU): un Clocking Wizard desde pl_clk0
        L += ["set ck [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz relojes_mmcm]",
              "set_property -dict [list CONFIG.PRIM_SOURCE {Global_buffer} CONFIG.USE_LOCKED {true} "
              "CONFIG.USE_RESET {true} CONFIG.RESET_TYPE {ACTIVE_LOW} \\"]
        for k, r in enumerate(mmcm, 1):
            L.append(f"    CONFIG.CLKOUT{k}_USED {{true}} CONFIG.CLK_OUT{k}_PORT {{{r['nombre']}}} "
                     f"CONFIG.CLKOUT{k}_REQUESTED_OUT_FREQ {{{r['mhz']}}} CONFIG.CLKOUT{k}_MATCHED_ROUTING {{true}} \\")
        L += ["] $ck", "connect_bd_net [get_bd_pins ps/pl_clk0] [get_bd_pins relojes_mmcm/clk_in1]",
              "connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_pins relojes_mmcm/resetn]"]
    for r in d["relojes"]:
        rc, rr = nv["relojes"][r["nombre"]]
        fuente = f"ps/pl_clk{ps_relojes.index(r) + 1}" if r in ps_relojes else f"relojes_mmcm/{r['nombre']}"
        L += [f"# dominio {r['nombre']}: {fuente} a {r['mhz']} MHz con su Processor System Reset",
              f"set rr [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_{r['nombre']}]",
              f"connect_bd_net [get_bd_pins {fuente}] [get_bd_pins rst_{r['nombre']}/slowest_sync_clk] "
              f"[get_bd_pins {cel}/{rc}]",
              *([f"connect_bd_net [get_bd_pins relojes_mmcm/locked] [get_bd_pins rst_{r['nombre']}/dcm_locked]"]
                if r in mmcm else []),
              f"connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_pins rst_{r['nombre']}/ext_reset_in]",
              *([f"connect_bd_net [get_bd_pins rst_{r['nombre']}/peripheral_aresetn] [get_bd_pins {cel}/{rr}]"]
                if r.get("reset") is not None or not d.get("hls_nombres") else []),
              f"set reloj({r['nombre']}) [get_bd_pins {fuente}]",
              f"set rstn({r['nombre']}) [get_bd_pins rst_{r['nombre']}/peripheral_aresetn]"]
    e = d["entradas"][0] if len(d["entradas"]) == 1 else None
    sl = d["salidas"][0] if len(d["salidas"]) == 1 else None
    lazo = e and sl and e["dw"] == sl["dw"] and e["tiene_last"] == sl["tiene_last"] and \
        bool(e["upartes"]) == bool(sl["upartes"]) and e.get("ancho_usuario") == sl.get("ancho_usuario")
    if lazo:
        cs, ce = sl["reloj"] or "", e["reloj"] or ""
        L += [f"# un flujo de entrada y uno de salida del mismo formato: {nv['flujo'][sl['nombre']]} → axis_data_fifo "
              f"→ {nv['flujo'][e['nombre']]}",
              "set fifo [create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo lazo_fifo]",
              "set_property CONFIG.FIFO_DEPTH {16} $fifo"]
        if cs != ce:
            L.append("set_property CONFIG.IS_ACLK_ASYNC {1} $fifo")
        L += [f"connect_bd_intf_net [get_bd_intf_pins {cel}/{nv['flujo'][sl['nombre']]}] [get_bd_intf_pins lazo_fifo/S_AXIS]",
              f"connect_bd_intf_net [get_bd_intf_pins lazo_fifo/M_AXIS] [get_bd_intf_pins {cel}/{nv['flujo'][e['nombre']]}]",
              f"connect_bd_net $reloj({cs}) [get_bd_pins lazo_fifo/s_axis_aclk]",
              f"connect_bd_net $rstn({cs}) [get_bd_pins lazo_fifo/s_axis_aresetn]"]
        if cs != ce:
            L.append(f"connect_bd_net $reloj({ce}) [get_bd_pins lazo_fifo/m_axis_aclk]")
    else:
        for f in d["entradas"] + d["salidas"]:
            ext = f"{nv['flujo'][f['nombre']]}_0"
            L += [f"make_bd_intf_pins_external -name {ext} [get_bd_intf_pins {cel}/{nv['flujo'][f['nombre']]}]",
                  f"set_property CONFIG.FREQ_HZ [get_property CONFIG.FREQ_HZ $reloj({f['reloj'] or ''})] "
                  f"[get_bd_intf_ports {ext}]"]
    for k, (intf, ps_p) in enumerate((d.get("maestros_ps") or {}).items()):
        # un maestro AXI de la IP a la DDR por un puerto HP/HPC del PS, con su SmartConnect, en el reloj del maestro
        r = next((r_["nombre"] for r_ in d["relojes"] if intf in (r_.get("interfaces") or [])), "")
        clk_ps = ps_p.replace("S_AXI_", "saxi").lower() + "_aclk"
        L += [f"set c [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc_ps{k}]",
              "set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] $c",
              f"connect_bd_intf_net [get_bd_intf_pins {cel}/{intf}] [get_bd_intf_pins smc_ps{k}/S00_AXI]",
              f"connect_bd_intf_net [get_bd_intf_pins smc_ps{k}/M00_AXI] [get_bd_intf_pins ps/{ps_p}]",
              f"connect_bd_net $reloj({r}) [get_bd_pins smc_ps{k}/aclk]",
              f"connect_bd_net $rstn({r}) [get_bd_pins smc_ps{k}/aresetn]",
              f"if {{[llength [get_bd_nets -quiet -of_objects [get_bd_pins ps/{clk_ps}]]] == 0}} "
              f"{{ connect_bd_net $reloj({r}) [get_bd_pins ps/{clk_ps}] }}"]
    for c in d["conduits"]:
        L.append(f"make_bd_pins_external [get_bd_pins {cel}/{nv['conduit'][c['nombre']]}]")
    if len(d["irqs"]) == 1:
        L.append(f"connect_bd_net [get_bd_pins {cel}/{nv['irq'][d['irqs'][0]['nombre']]}] [get_bd_pins ps/pl_ps_irq0]")
    elif d["irqs"]:
        L += ["set cc [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq_concat]",
              f"set_property CONFIG.NUM_PORTS {len(d['irqs'])} $cc"]
        for k, i in enumerate(d["irqs"]):
            L.append(f"connect_bd_net [get_bd_pins {cel}/{nv['irq'][i['nombre']]}] [get_bd_pins irq_concat/In{k}]")
        L.append("connect_bd_net [get_bd_pins irq_concat/dout] [get_bd_pins ps/pl_ps_irq0]")
    L += ["assign_bd_address"]
    if not d.get("hls_nombres"):
        L += ["# 4 KiB por IP, como en el capítulo 21 (Vivado da 64 KiB si no se le dice)",
          f"foreach sg [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] -filter {{NAME =~ *{cel}*}}] {{",
              "    if {[get_property RANGE $sg] > 4096 && [get_property RANGE $sg] <= 65536} { catch {set_property range 4K $sg} }",
              "}"]
    L += ["set validado [expr {[catch {validate_bd_design} msg] == 0}]", "save_bd_design", ""]
    return "\n".join(L)


# ---------------------------------------------------------------- Platform Designer y LiteX
def hw_tcl(d):
    n, iw = d["nombre"], d["aw"] - 2
    bn = nombres_avalon(d)
    pf = avalon_perfil(d)
    nucleo = d["nucleo"]["ficheros"]
    fich = [Path(f).name for f in ficheros_rtl(d, "avalon")]
    fich = [fich[1], fich[0]] + fich[2:]
    L = [f"# {GEN}",
         f"# {d['carpeta']}: componente de Platform Designer (Quartus) para {n}_avalon. No se ha ejecutado aquí",
         "# (Quartus no está instalado): comprobar en Platform Designer.",
         "package require -exact qsys 16.1", f"set_module_property NAME {n}_avalon",
         f'set_module_property DISPLAY_NAME {_tcl(d["titulo"] + " (libro, " + d["clave"] + ")")}',
         f"set_module_property VERSION {d['version']}", 'set_module_property GROUP "Libro FPGA"', "",
         'add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""', f"set_fileset_property QUARTUS_SYNTH TOP_LEVEL {n}_avalon"]
    for k, f in enumerate(fich):
        L.append(f"add_fileset_file {f} VERILOG PATH ../rtl/{f}" + (" TOP_LEVEL_FILE" if k == 0 else ""))
    for f in nucleo:
        tipo = "VHDL" if Path(f).suffix in (".vhd", ".vhdl") else "VERILOG"
        L.append(f"add_fileset_file {Path(f).name} {tipo} PATH ../../{f}")
    for f in d["nucleo"]["datos"]:
        L.append(f"add_fileset_file {Path(f).name} OTHER PATH ../../{f}")
    for k, v in d["parametros"].items():
        if v["expone"]:
            L += [f"add_parameter {k} {'STRING' if isinstance(v['valor'], str) else 'INTEGER'} {v['valor']}",
                  f"set_parameter_property {k} HDL_PARAMETER true"]
    relojes = [("clock", "clk", "reset", "reset")] + [
        (f"clock_{r['nombre']}", bn["rclk"](r["nombre"]), f"reset_{r['nombre']}", bn["rrst"](r["nombre"]))
        for r in d["relojes"]]
    for ci, cp, ri, rp in relojes:
        L += ["", f"add_interface {ci} clock end", f"add_interface_port {ci} {cp} clk Input 1",
              f"add_interface {ri} reset end", f"set_interface_property {ri} associatedClock {ci}",
              f"set_interface_property {ri} synchronousEdges BOTH", f"add_interface_port {ri} {rp} reset Input 1"]
    L += ["", "add_interface avs avalon end", "set_interface_property avs addressUnits WORDS",
          "set_interface_property avs associatedClock clock", "set_interface_property avs associatedReset reset",
          f"set_interface_property avs readLatency {0 if pf['espera'] or pf['datovalido'] else pf['latencia']}",
          "set_interface_property avs readWaitTime 0",
          "set_interface_property avs writeWaitTime 0", "set_interface_property avs maximumPendingReadTransactions "
          f"{1 if pf['datovalido'] else 0}"]
    for p, di, w in bus_puertos(d, "avalon"):
        L.append(f"add_interface_port avs {p} {p[4:]} {'Input' if di == 'input' else 'Output'} {w}")

    def dom(f):
        return ("clock", "reset") if not f["reloj"] else (f"clock_{f['reloj']}", f"reset_{f['reloj']}")
    for lado, lista in (("s", d["entradas"]), ("m", d["salidas"])):
        for f in lista:
            q = bn[lado](f["nombre"])
            itf = ("asi_" if lado == "s" else "aso_") + f["nombre"]
            fin, e, s_ = ("end", "Input", "Output") if lado == "s" else ("start", "Output", "Input")
            ci, ri = dom(f)
            L += ["", f"add_interface {itf} avalon_streaming {fin}", f"set_interface_property {itf} associatedClock {ci}",
                  f"set_interface_property {itf} associatedReset {ri}", f"set_interface_property {itf} dataBitsPerSymbol {f['dw']}",
                  f"set_interface_property {itf} readyLatency 0",
                  f"add_interface_port {itf} {q['data']} data {e} {f['dw']}", f"add_interface_port {itf} {q['valid']} valid {e} 1",
                  f"add_interface_port {itf} {q['ready']} ready {s_} 1"]
            if f["tiene_last"]:
                L += [f"add_interface_port {itf} {q['first']} startofpacket {e} 1",
                      f"add_interface_port {itf} {q['last']} endofpacket {e} 1"]
            if f["upartes"]:
                L.append(f"add_interface_port {itf} {q['user']} channel {e} {f['ancho_usuario']}")
    for i in d["irqs"]:
        p = bn["irq"](i["nombre"])
        L += ["", f"add_interface {i['nombre']} interrupt end", f"set_interface_property {i['nombre']} associatedAddressablePoint avs",
              f"set_interface_property {i['nombre']} associatedClock clock", f"set_interface_property {i['nombre']} associatedReset reset",
              f"add_interface_port {i['nombre']} {p} irq Output 1"]
    for c in d["conduits"]:
        p = bn["conduit"](c["nombre"])
        L += ["", f"add_interface {c['nombre']} conduit end",
              f"add_interface_port {c['nombre']} {p} {c['nombre']} {'Output' if c['dir'] == 'output' else 'Input'} {c['ancho']}"]
    if any(not v.isdigit() for v in d["anchos"].values()):
        L += ["", "# a verificar: los anchos que dependen de un parámetro se han escrito con su valor por defecto"]
    return "\n".join(L) + "\n"


def litex_py(d):
    n = d["nombre"]
    clase = "".join(p.capitalize() for p in n.split("_")) + "IP"
    bn = nombres_wb(d)
    nucleo = [f for f in d["nucleo"]["ficheros"]]
    L = [f'"""{GEN}', "", f"{d['carpeta']}: «{d['titulo']}» como módulo de LiteX: Wishbone (self.bus), flujos",
         "stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.",
         "Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:",
         f"    self.submodules.{n} = m = {clase}(self.platform)",
         f'    self.bus.add_slave("{n}", m.bus, SoCRegion(size=0x{max(0x1000, 1 << d["aw"]):X}, cached=False))',
         '"""', "from pathlib import Path", "", "from migen import ClockSignal, Instance, Module, ResetSignal, Signal",
         "from litex.soc.interconnect import stream, wishbone", "",
         "AQUI = Path(__file__).resolve().parents[1]", "", "",
         f"class {clase}(Module):",
         "    def __init__(self, platform, cd=\"sys\", dominios=None, **parametros):",
         "        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX",
         "        self.bus = b = wishbone.Interface(data_width=32)"]
    for f in d["entradas"]:
        L.append(f"        self.sink_{f['nombre']} = stream.Endpoint([(\"data\", {f['dw']})])")
    for f in d["salidas"]:
        L.append(f"        self.source_{f['nombre']} = stream.Endpoint([(\"data\", {f['dw']})])")
    for i in d["irqs"]:
        L.append(f"        self.{i['nombre']} = Signal()")
    for c in d["conduits"]:
        L.append(f"        self.{c['nombre']} = Signal({c['ancho']})")
    L += ["        con = dict(", "            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),"]
    for r in d["relojes"]:
        L.append(f"            i_{bn['rclk'](r['nombre'])}=ClockSignal(dominios.get(\"{r['nombre']}\", cd)), "
                 f"i_{bn['rrst'](r['nombre'])}=ResetSignal(dominios.get(\"{r['nombre']}\", cd)),")
    for p, di, w in bus_puertos(d, "wb"):
        campo = {"cyc_i": "cyc", "stb_i": "stb", "we_i": "we", "adr_i": f"adr[:{w}]", "sel_i": "sel", "dat_i": "dat_w",
                 "dat_o": "dat_r", "ack_o": "ack", "err_o": "err"}[p[3:]]
        L.append(f"            {'i' if di == 'input' else 'o'}_{p}=b.{campo},")
    for lado, lista in (("s", d["entradas"]), ("m", d["salidas"])):
        for f in lista:
            q = bn[lado](f["nombre"])
            ep = f"self.{'sink' if lado == 's' else 'source'}_{f['nombre']}"
            e, s_ = ("i", "o") if lado == "s" else ("o", "i")
            L.append(f"            {e}_{q['valid']}={ep}.valid, {s_}_{q['ready']}={ep}.ready, {e}_{q['data']}={ep}.data,")
            if f["tiene_last"]:
                L.append(f"            {e}_{q['first']}={ep}.first, {e}_{q['last']}={ep}.last,")
    for i in d["irqs"]:
        L.append(f"            o_{i['nombre']}=self.{i['nombre']},")
    for c in d["conduits"]:
        L.append(f"            {'o' if c['dir'] == 'output' else 'i'}_{c['nombre']}=self.{c['nombre']},")
    L += ["        )", "        con.update({f\"p_{k}\": v for k, v in parametros.items()})",
          f"        self.specials += Instance(\"{n}_wb\", **con)",
          "        for f in (" + ", ".join(f'"ip/{f}"' for f in ficheros_rtl(d, "wb")) +
          "".join(f", \"{f}\"" for f in nucleo) + "):",
          "            platform.add_source(str(AQUI.parent / f))", ""]
    return "\n".join(L)


# ---------------------------------------------------------------- todo junto
def generados(d) -> dict[str, str]:
    n = d["nombre"]
    out = {f"rtl/{n}_ip.v": rtl_ip(d), f"rtl/{n}_axi.v": rtl_axi(d), f"rtl/{n}_avalon.v": rtl_avalon(d),
           f"rtl/{n}_wb.v": rtl_wb(d), f"sw/{n}.h": cabecera_c(d), f"sw/{n}.c": fuente_c(d),
           f"ipxact/{n}_axi.xml": ipxact(d), "vivado/kv260_bd.tcl": tcl_bd(d),
           f"quartus/{n}_avalon_hw.tcl": hw_tcl(d), f"litex/{n}_litex.py": litex_py(d),
           "doc/ip.json": doc_json(d), "doc/registros.html": doc_html(d)}
    if not d.get("hls"):
        out["vivado/empaqueta.tcl"] = tcl_empaqueta(d)
    if d["fifo"]:
        out[f"rtl/{n}_fifo.v"] = rtl_fifo(d)
    if d["nativo"]:
        out[f"rtl/{n}_puente.v"] = rtl_puentes(d)
    return out


def escribe(diseno: Path, d=None) -> dict:
    d = d or lee(diseno)
    dest = Path(diseno).resolve() / "ip"
    for k, v in generados(d).items():   # solo lo que cambia: la fecha de lo demás dice que el banco sigue al día
        (dest / k).parent.mkdir(parents=True, exist_ok=True)
        if not (dest / k).is_file() or (dest / k).read_text(encoding="utf-8") != v:
            (dest / k).write_text(v, encoding="utf-8")
    return d


def distintos(diseno: Path) -> list[str]:
    d = lee(diseno)
    dest = Path(diseno).resolve() / "ip"
    g = generados(d)
    malos = [k for k, v in g.items() if not (dest / k).is_file() or (dest / k).read_text(encoding="utf-8") != v]
    sobran = [str(f.relative_to(dest)) for f in dest.rglob("*") if f.is_file() and "__pycache__" not in f.parts
              and str(f.relative_to(dest)) not in g and f.relative_to(dest).parts[0] != "hls"]
    return malos + [f"{x} (sobra)" for x in sobran]


# ---------------------------------------------------------------- banco cocotb de la IP
def netlist_vhdl(d) -> Path:
    """Icarus no lee VHDL: el núcleo VHDL se simula como lo sintetiza Vivado (write_verilog -mode funcsim, con las
    primitivas UNISIM). Se rehace si cambian las fuentes; corre bajo el flock de Vivado."""
    dir_b = CONSTRUCCION / d["carpeta"] / "funcsim"
    dir_b.mkdir(parents=True, exist_ok=True)
    sal = dir_b / f"{d['nucleo']['modulo']}_funcsim.v"
    fuentes = [d["dir"] / f for f in d["nucleo"]["ficheros"]]
    if sal.is_file() and sal.stat().st_mtime > max(f.stat().st_mtime for f in fuentes) and \
            sal.stat().st_mtime > (d["dir"] / "ip.yaml").stat().st_mtime:
        return sal
    gen = " ".join(f"-generic {k}={v['valor']}" for k, v in d["parametros"].items() if isinstance(v["valor"], int))
    tcl = dir_b / "funcsim.tcl"
    tcl.write_text("set_param general.maxThreads 4\n"
                   f"read_vhdl -vhdl2008 [list {' '.join(str(f) for f in fuentes)}]\n"
                   f"synth_design -top {d['nucleo']['modulo']} -part xck26-sfvc784-2LV-c -mode out_of_context "
                   f"-flatten_hierarchy full {gen}\n"
                   f"write_verilog -force -mode funcsim {sal}\n", encoding="utf-8")
    p = vivado(["-source", tcl], dir_b, 1800)
    if p.returncode or not sal.is_file():
        raise ErrorIP(f"Vivado no da el netlist funcsim: {(p.stdout + p.stderr)[-1500:]}")
    return sal


VIVADO = Path("/tools/Xilinx2/Vivado/2024.2/bin/vivado")
CERROJO = Path(os.environ.get("VIVADO_LOCK", "/tmp/claude-1000/-home-manuel-proyectos-fabrica-agentes/"
                                             "bd711d3f-4113-429e-b675-5dc0a85ce8e2/scratchpad/vivado.lock"))


def vivado(args, cwd, tiempo=3600):
    """Vivado en lote, de uno en uno (flock) y con tope de 8 GB; ya con el cerrojo, espera a tener 20 GB libres."""
    espera = ('while [ "$(awk \'/MemAvailable/{print int($2/1048576)}\' /proc/meminfo)" -lt 20 ]; do '
              'echo "esperando memoria" >&2; sleep 60; done; exec "$@"')
    return ejecuta(["flock", CERROJO, "sh", "-c", espera, "sh", VIVADO, "-mode", "batch", "-nojournal", "-log",
                    "vivado.log", *args], cwd, tiempo)


def banco(diseno: Path, variantes=VARIANTES) -> dict:
    """Pasa herramientas/ip_banco.py por cada envoltorio con Icarus; escribe evidencia/<diseño>-ip-banco.json."""
    d = escribe(diseno)
    n = d["nombre"]
    ipd = d["dir"] / "ip"
    extra_args = []
    if d["nucleo"]["lenguaje"] == "vhdl":
        nucleo = [netlist_vhdl(d)]
        uni = VIVADO.parents[1] / "data" / "verilog" / "src"
        nucleo.append(uni / "glbl.v")
        extra_args = ["-y", str(uni / "unisims"), "-s", "glbl", "-D", "IP_FUNCSIM"]
    else:
        nucleo = [d["dir"] / f for f in d["nucleo"]["ficheros"]]
    res = {"diseno": d["carpeta"], "vlnv": d["vlnv"], "fecha": time.time(), "variantes": {}}
    for v in variantes:
        dir_b = CONSTRUCCION / d["carpeta"] / f"banco-{v}"
        if dir_b.exists():
            shutil.rmtree(dir_b)
        dir_b.mkdir(parents=True)
        for f in d["nucleo"]["datos"]:
            shutil.copy(d["dir"] / f, dir_b / Path(f).name)
        pars = {k: v_["valor"] for k, v_ in d["parametros"].items() if v_["expone"]}
        pars.update((d["prueba"].get("parametros") or {}))
        orden = [sys.executable, "-c", _LANZA, json.dumps({
            "fuentes": [str(x) for x in nucleo + [ipd / f for f in ficheros_rtl(d, v)]], "top": f"{n}_{v}",
            "dir": str(dir_b), "parametros": pars, "args": extra_args,
            "rutas": [str(REPO / "herramientas"), str(d["dir"])] + os.environ.get("IP_RUTAS_BANCO", "").split(":")})]
        t0 = time.time()
        p = ejecuta(orden, dir_b, 1800, {"IP_DISENO": str(d["dir"]), "IP_VARIANTE": v})
        xml = next(dir_b.rglob("results.xml"), None)
        pas, fal, casos = 0, 0, {}
        if xml:
            import xml.etree.ElementTree as ET
            for caso in ET.parse(xml).getroot().iter("testcase"):
                malo = caso.find("failure") is not None or caso.find("error") is not None
                casos[caso.get("name")] = "falla" if malo else "pasa"
                fal += malo
                pas += not malo
        r = {"pasan": pas, "fallan": fal, "casos": casos, "segundos": round(time.time() - t0, 1)}
        if p.memoria_agotada:
            r["estado"] = "memoria"
        elif p.returncode and not xml:
            r["error"] = (p.stdout + p.stderr)[-2000:]
        res["variantes"][v] = r
        print(f"  {v}: {pas} pasan, {fal} fallan ({r['segundos']} s)" + (" ERROR" if "error" in r else ""), flush=True)
        if "error" in r:
            print(r["error"][-1500:])
    res["pasa"] = all(r["pasan"] and not r["fallan"] for r in res["variantes"].values())
    (EVIDENCIA / f"{d['carpeta']}-ip-banco.json").write_text(json.dumps(res, ensure_ascii=False, indent=1) + "\n",
                                                             encoding="utf-8")
    return res


_LANZA = """
import json, sys
a = json.loads(sys.argv[1])
sys.path[:0] = a["rutas"]
from cocotb_tools.runner import get_runner
r = get_runner("icarus")
r.build(sources=a["fuentes"], hdl_toplevel=a["top"], build_dir=a["dir"], timescale=("1ns", "1ps"),
        parameters=a["parametros"], build_args=a["args"], always=True)
import os
r.test(hdl_toplevel=a["top"], test_module=os.environ.get("IP_MODULO_BANCO", "ip_banco"), build_dir=a["dir"],
       test_dir=a["dir"])
"""


def disenos_con_ip():
    """Los diseños con ip.yaml que genera ip.py (las compuestas las construye ip_vivado.py)."""
    return sorted(p.parent for p in (REPO / "hdl").glob("*/ip.yaml")
                  if not (yaml.safe_load(p.read_text(encoding="utf-8")) or {}).get("compuesta"))


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.split("----")[0])
        return 0
    lista = disenos_con_ip() if argv[0] == "--todos" else [REPO / argv[0]]
    malos = 0
    for dis in lista:
        try:
            if "--hls" in argv:
                print(f"{dis.name}: Vitis HLS {hls(dis)}", flush=True)
                if "--banco" not in argv:
                    escribe(dis)
                    continue
            if "--compara" in argv:
                x = distintos(dis)
                print(f"{dis.name}: " + ("al día" if not x else "distintos: " + ", ".join(x)))
                malos += bool(x)
            elif "--banco" in argv:
                print(dis.name, flush=True)
                malos += not banco(dis)["pasa"]
            else:
                d = escribe(dis)
                print(f"{dis.name}: {d['vlnv']}, {len(d['registros'])} registros, {1 << d['aw']} bytes")
        except ErrorIP as e:
            print(f"{dis.name}: ERROR {e}")
            malos += 1
    return 1 if malos else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
