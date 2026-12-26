"""herramientas/sistema.py: sistemas de varias IP del libro unidas entre sí por AXI4-Stream (sistemas/SN-nombre/).

Cada IP del libro se valida sola con el PS (herramientas/ip_vivado.py); aquí se unen varias en una cadena, como se hace
en un producto: el flujo de salida de una entra en la siguiente, los registros de todas cuelgan del mismo SmartConnect,
las interrupciones se juntan en un xlconcat y lo que entra o sale de la cadena va a un AXI DMA hacia la DDR o a
patillas. No se toca el RTL de ningún núcleo ni ninguna IP: se usan los envoltorios generados (hdl/NNx/ip/rtl/<n>_axi.v
para el banco y la IP empaquetada por ip_vivado.py, .construccion/ip/NNx/repo, para Vivado).

Uso (desde repo/, con ~/.venvs/fpga/bin/python):
  python herramientas/sistema.py sistemas/S3-radio-qpsk --banco    banco cocotb de la cadena contra la composición de
                                                                  los modelos; evidencia/S3-sistema-banco.json
  python herramientas/sistema.py sistemas/S3-radio-qpsk --vivado   diseño de bloques de la KV260, validate_bd_design,
                                                                  síntesis, implementación, bitstream y XSA;
                                                                  evidencia/S3-sistema.json y S3-sistema-bd.json
  python herramientas/sistema.py sistemas/S3-radio-qpsk --c        sw/direcciones.h (de la evidencia de Vivado) y gcc
                                                                  del driver sw/main.c contra las cabeceras de cada IP
  python herramientas/sistema.py sistemas/S3-radio-qpsk --tcl      solo escribe el Tcl (no ejecuta Vivado)
Todo lo que ejecuta código (Icarus y cocotb, Vivado) corre con el tope de memoria de herramientas/ip.py (8 GB, sin
swap, esperando a tener 20 GB disponibles); Vivado, además, bajo el flock de VIVADO_LOCK, con maxThreads 4 y
launch_runs -jobs 1.

---------------------------------------------------------------- el formato de sistema.yaml
nombre: s3_qpsk                 # prefijo del diseño de bloques, del top del banco y de los adaptadores
titulo: Radio QPSK en bucle
capitulo: 46
relojes:                        # dominios además de aclk (pl_clk0 a 100 MHz, el de todas las IP por defecto)
  - {nombre: pclk, hz: 24000000, banco_ns: 30}     # entra por una patilla; en el banco, un reloj de banco_ns
celdas:                         # las IP del libro: diseño hdl/NNx y nombre de la celda
  - {nombre: mod, diseno: 46a-mod-qpsk, parametros: {}, relojes: {pclk: pclk}}   # relojes: puerto de la IP → del sistema
adaptadores:                    # piezas de unión que no son IP del libro (no hay que tocar las IP)
  - {nombre: a_k, tipo: campos, entrada: {ancho: 16}, salida: {ancho: 8, usuario: 1},
     datos: "s_axis_tdata[7:0]", usuario: "s_axis_tdata[8]", ultimo: 64}
                                #   campos: módulo Verilog generado aquí (Vivado lo pone como module reference);
                                #   datos/usuario: expresiones Verilog de s_axis_tdata y s_axis_tuser; ultimo: tlast cada N
  - {nombre: cdc, tipo: cdc, de: pclk, ancho: 8, usuario: 1, profundidad: 16}
                                #   cdc: cambio de reloj de «de» a aclk; Vivado: axis_data_fifo con IS_ACLK_ASYNC (PG085);
                                #   en el banco, una FIFO asíncrona de punteros Gray escrita aquí
  - {nombre: enl, tipo: rtl, fichero: rtl/enlace.v, modulo: enlace, parametros: {DESFASE: 3}}
                                #   rtl: un módulo del propio sistema (sistemas/SN/rtl/), igual en el banco y en Vivado
conexiones:                     # flujos: maestro → esclavo (celda/interfaz); el mismo ancho de tdata y de tuser
  - [mod/m_axis_iq, dem/s_axis_iq]
hilos:                          # señales sueltas entre celdas (salida → entrada)
  - [ali/sal, enl/sal]
entradas:                       # flujos que llegan de la DDR por el AXI DMA (MM2S)
  - {a: mod/s_axis_d}
salidas:                        # flujos que van a la DDR por el AXI DMA (S2MM): necesitan tlast
  - {de: dma_z/m_axis}
patillas: {mic_pdm_clk: H12}    # puertos externos (los conduits que quedan sueltos, <celda>_<conduit>) en el Pmod;
                                # los que no están aquí, sin patilla (bitstream con UCIO-1 rebajado a aviso)
prueba:                         # el banco de la cadena (herramientas/sistema_banco.py)
  parametros: {son.K: 6}        # sustituyen a los de las celdas en el banco (simulación más corta)
  bucle: {uart/rxd: uart/txd}   # conduits unidos en el banco (entrada: salida)
  programa: [{mod.CTRL.EN: 0}]  # escrituras por AXI4-Lite antes de arrancar (celda.REG o celda.REG.CAMPO)
  despues: [{mod.CTRL.EN: 1}]   # escrituras «espera» ciclos después de arrancar los flujos
  espera: 400
  entradas: {mod/s_axis_d: "azar(400, 0, 3, 46)"}     # palabras o (dato, tuser); expresiones de Python con modelo
  conduits:                     # entradas de conduit que da el banco
    - {puertos: [cam/vsync, cam/href, cam/d], reloj: pclk, valores: "modelo.camara(...)"}   # un valor por ciclo
    - {puerto: mic/pdm_dat, flanco: mic/pdm_clk, valores: "modelo.pdm(...)"}            # uno tras cada flanco
  salidas: {dma_z/m_axis: "modelo.cadena(entradas['mod/s_axis_d'])"}   # lo que debe salir (prefijo)
  registros: {ali.ESTADO.BLOQUEADO: 1}       # lecturas al final por AXI4-Lite
  p_valido: 0.6                 # probabilidad de tvalid en cada ciclo en las entradas (huecos al azar)
  p_listo: 0.5                  # probabilidad de tready en cada ciclo en las salidas (contrapresión al azar)
  ciclos: 200000                # tope de ciclos de aclk
Las expresiones ven: modelo (sistemas/SN/modelo.py), entradas (lo ya calculado), los parámetros de la prueba con su
nombre «celda_PAR», math, random y azar(n, lo, hi, semilla). Un texto de varias líneas se ejecuta y deja «resultado».
"""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

import yaml

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ip as G  # noqa: E402

REPO = G.REPO
CONSTR = REPO / ".construccion" / "sistemas"
EVID = G.EVIDENCIA
PARTE, PLACA = "xck26-sfvc784-2LV-c", "xilinx.com:kv260_som:part0:1.4"
BASE, PASO = 0xA000_0000, 0x1_0000        # cada esclavo en su ventana de 64 KiB alineada, como en el capítulo 22
RANGO_IP, RANGO_DMA = "4K", "64K"
HZ_PL0 = 99_999_001                        # lo que da de verdad pl_clk0 en la KV260 (herramientas/ip_vivado.py)

RE_PUERTO = re.compile(r"^\s*(input|output)\s+(?:wire|reg)\s*(?:signed\s*)?(?:\[(\d+):0\])?\s*(\w+)\s*,?\s*(?://.*)?$",
                       re.M)
RE_PARAM = re.compile(r"parameter\s+(?:integer\s+)?(\w+)\s*=\s*([^,\)\n]+)")


class ErrorSistema(ValueError):
    pass


# ---------------------------------------------------------------- lectura
def puertos_verilog(texto: str, modulo: str) -> tuple[dict, dict]:
    """(parámetros {nombre: valor}, puertos {nombre: (dir, ancho)}) de la cabecera de un módulo Verilog-2005."""
    i = texto.index(f"module {modulo}")
    j = texto.index(");", i)
    cab = texto[i:j + 2]
    params = {k: v.strip() for k, v in RE_PARAM.findall(cab.split("(", 2)[1] if "#(" in cab else "")}
    pt = {n: (d, int(w) + 1 if w else 1) for d, w, n in RE_PUERTO.findall(cab)}
    return params, pt


def _flujos(puertos: dict) -> dict:
    """Interfaces AXI4-Stream de una lista de puertos: {pin: {modo, dw, uw, last}}."""
    out = {}
    for n, (di, w) in puertos.items():
        m = re.match(r"^([sm]_axis(?:_\w+?)?)_tdata$", n)
        if m:
            p = m.group(1)
            out[p] = {"modo": "esclavo" if p.startswith("s") else "maestro", "dw": w,
                      "uw": puertos.get(f"{p}_tuser", (None, 0))[1], "last": f"{p}_tlast" in puertos}
    return out


def carga(sdir: Path) -> dict:
    sdir = Path(sdir).resolve()
    y = yaml.safe_load((sdir / "sistema.yaml").read_text(encoding="utf-8"))
    S = {"dir": sdir, "carpeta": sdir.name, "clave": sdir.name.split("-")[0], "y": y, "nombre": y["nombre"],
         "celdas": {}, "adaptadores": {}, "relojes": {r["nombre"]: r for r in y.get("relojes") or []}}
    for c in y["celdas"]:
        dd = REPO / "hdl" / c["diseno"]
        doc = json.loads((dd / "ip" / "doc" / "ip.json").read_text(encoding="utf-8"))
        ipy = yaml.safe_load((dd / "ip.yaml").read_text(encoding="utf-8"))
        n, mod = doc["nombre"], doc["modulos"]["axi"]
        envol = dd / "ip" / "rtl" / f"{n}_axi.v"
        params, pt = puertos_verilog(envol.read_text(encoding="utf-8"), mod)
        rtl = [dd / f for f in ipy["nucleo"]["ficheros"]] + \
              [dd / "ip" / "rtl" / f for f in (f"{n}_ip.v", f"{n}_fifo.v", f"{n}_puente.v", f"{n}_axi.v")
               if (dd / "ip" / "rtl" / f).is_file()]
        tipos = {i["nombre"]: i for i in doc["interfaces"]["axi"]}
        S["celdas"][c["nombre"]] = {
            "nombre": c["nombre"], "diseno": c["diseno"], "dir": dd, "doc": doc, "modulo": mod, "vlnv": doc["vlnv"],
            "params": params, "puertos": pt, "flujos": _flujos(pt), "rtl": rtl,
            "datos": [dd / f for f in (ipy["nucleo"].get("datos") or [])],
            "conduits": [k for k, v in tipos.items() if v["tipo"] == "conduit"],
            "irqs": [k for k, v in tipos.items() if v["tipo"] == "interrupción"],
            "relojes_ip": [(r["nombre"], f"{r['nombre']}_aresetn") for r in doc.get("relojes") or []],
            "relojes": c.get("relojes") or {}, "parametros": c.get("parametros") or {},
            "repo": REPO / ".construccion" / "ip" / c["diseno"] / "repo"}
        if pt.get("aclk") is None:
            raise ErrorSistema(f"{c['nombre']}: el envoltorio {mod} no tiene aclk")
    for a in y.get("adaptadores") or []:
        A = dict(a)
        if a["tipo"] == "campos":
            A["modulo"] = f"{S['nombre']}_{a['nombre']}"
            A["texto"] = verilog_campos(A)
        elif a["tipo"] == "cdc":
            A["modulo"] = f"{S['nombre']}_cdc"
            A["texto"] = VERILOG_CDC.replace("@MOD@", A["modulo"])
        elif a["tipo"] == "rtl":
            A["fichero"] = sdir / a["fichero"]
            A["texto"] = A["fichero"].read_text(encoding="utf-8")
        else:
            raise ErrorSistema(f"adaptador {a['nombre']}: tipo {a['tipo']} desconocido")
        if a["tipo"] == "cdc":
            dw, uw = a["ancho"], a.get("usuario", 0)
            pt = {"s_axis_tdata": ("input", dw), "s_axis_tvalid": ("input", 1), "s_axis_tready": ("output", 1),
                  "m_axis_tdata": ("output", dw), "m_axis_tvalid": ("output", 1), "m_axis_tready": ("input", 1)}
            if uw:
                pt.update(s_axis_tuser=("input", uw), m_axis_tuser=("output", uw))
            A["puertos"], A["params"] = pt, {}
        else:
            A["params"], A["puertos"] = puertos_verilog(A["texto"], A["modulo"])
        A["flujos"] = _flujos(A["puertos"])
        A["parametros"] = a.get("parametros") or {}
        S["adaptadores"][a["nombre"]] = A
    S["conexiones"] = [tuple(x) for x in y.get("conexiones") or []]
    S["hilos"] = [tuple(x) for x in y.get("hilos") or []]
    S["entradas"] = [e["a"] for e in y.get("entradas") or []]
    S["salidas"] = [e["de"] for e in y.get("salidas") or []]
    comprueba(S)
    return S


def bloque(S, nombre):
    return S["celdas"].get(nombre) or S["adaptadores"][nombre]


def flujo(S, ruta):
    c, p = ruta.split("/")
    b = bloque(S, c)
    if p not in b["flujos"]:
        raise ErrorSistema(f"{ruta}: {c} no tiene esa interfaz AXI4-Stream ({', '.join(b['flujos'])})")
    return b["flujos"][p]


def comprueba(S):
    """Cada conexión, de un maestro a un esclavo con el mismo tdata y el mismo tuser; nada conectado dos veces."""
    usados = set()
    for a, b in S["conexiones"]:
        fa, fb = flujo(S, a), flujo(S, b)
        if fa["modo"] != "maestro" or fb["modo"] != "esclavo":
            raise ErrorSistema(f"{a} → {b}: va de un maestro (m_axis) a un esclavo (s_axis)")
        if fa["dw"] != fb["dw"]:
            raise ErrorSistema(f"{a} → {b}: tdata de {fa['dw']} y de {fb['dw']} bits (pon un adaptador)")
        if fa["uw"] != fb["uw"]:
            raise ErrorSistema(f"{a} → {b}: tuser de {fa['uw']} y de {fb['uw']} bits (pon un adaptador)")
        for x in (a, b):
            if x in usados:
                raise ErrorSistema(f"{x} está conectado dos veces")
            usados.add(x)
    for x in S["entradas"] + S["salidas"]:
        if x in usados:
            raise ErrorSistema(f"{x}: conectado y además al DMA")
        flujo(S, x)


# ---------------------------------------------------------------- adaptadores
def verilog_campos(a) -> str:
    e, s = a["entrada"], a["salida"]
    de, ue, ds, us = e["ancho"], e.get("usuario", 0), s["ancho"], s.get("usuario", 0)
    n_ult = a.get("ultimo")
    busif = "s_axis:m_axis"
    L = [f"// GENERADO por herramientas/sistema.py desde sistema.yaml: no editar a mano.",
         f"// Adaptador {a['nombre']}: {a.get('descripcion', 'cambia los campos de un flujo AXI4-Stream')}.",
         "// Combinacional en tvalid/tready/tdata; con «ultimo», tlast cada N palabras.",
         f"module {a['modulo']} (",
         '    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)',
         f'    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF {busif}, ASSOCIATED_RESET aresetn" *)',
         "    input  wire aclk,",
         '    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)',
         '    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)',
         "    input  wire aresetn,",
         f"    input  wire [{de - 1}:0] s_axis_tdata,", "    input  wire s_axis_tvalid,", "    output wire s_axis_tready,"]
    if ue:
        L.append(f"    input  wire [{ue - 1}:0] s_axis_tuser,")
    L += [f"    output wire [{ds - 1}:0] m_axis_tdata,", "    output wire m_axis_tvalid,"]
    if us:
        L.append(f"    output wire [{us - 1}:0] m_axis_tuser,")
    if n_ult:
        L.append("    output wire m_axis_tlast,")
    L += ["    input  wire m_axis_tready", ");",
          "    assign m_axis_tvalid = s_axis_tvalid;", "    assign s_axis_tready = m_axis_tready;",
          f"    assign m_axis_tdata = {a.get('datos', 's_axis_tdata')};"]
    if us:
        L.append(f"    assign m_axis_tuser = {a['usuario']};")
    if n_ult:
        w = max(1, (int(n_ult) - 1).bit_length())
        L += [f"    reg [{w - 1}:0] cuenta;",
              "    always @(posedge aclk)",
              "        if (!aresetn) cuenta <= 0;",
              f"        else if (s_axis_tvalid && m_axis_tready) cuenta <= (cuenta == {int(n_ult) - 1}) ? 0 : cuenta + 1'b1;",
              f"    assign m_axis_tlast = (cuenta == {int(n_ult) - 1});"]
    L += ["endmodule", ""]
    return "\n".join(L)


# FIFO asíncrona del banco (punteros Gray, dos biestables de sincronización): hace en la simulación lo que hace el
# axis_data_fifo de dos relojes de AMD en Vivado (PG085), que Icarus no puede simular
VERILOG_CDC = """// GENERADO por herramientas/sistema.py: FIFO AXI4-Stream de dos relojes para el banco (en Vivado, axis_data_fifo).
module @MOD@ #(parameter DW = 8, parameter UW = 1, parameter AW = 4) (
    input  wire s_axis_aclk, input wire s_axis_aresetn,
    input  wire [DW-1:0] s_axis_tdata, input wire [UW-1:0] s_axis_tuser, input wire s_axis_tvalid,
    output wire s_axis_tready,
    input  wire m_axis_aclk, input wire m_axis_aresetn,
    output wire [DW-1:0] m_axis_tdata, output wire [UW-1:0] m_axis_tuser, output wire m_axis_tvalid,
    input  wire m_axis_tready
);
    reg [DW+UW-1:0] mem [0:(1<<AW)-1];
    reg [AW:0] wb, wg, rb, rg, wg_r1, wg_r2, rg_w1, rg_w2;
    wire [AW:0] wb_n = wb + 1'b1, rb_n = rb + 1'b1;
    wire lleno = (wg == {~rg_w2[AW:AW-1], rg_w2[AW-2:0]});
    wire vacio = (rg == wg_r2);
    assign s_axis_tready = ~lleno & s_axis_aresetn;
    assign m_axis_tvalid = ~vacio;
    assign {m_axis_tuser, m_axis_tdata} = mem[rb[AW-1:0]];
    always @(posedge s_axis_aclk)
        if (!s_axis_aresetn) begin wb <= 0; wg <= 0; rg_w1 <= 0; rg_w2 <= 0; end
        else begin
            rg_w1 <= rg; rg_w2 <= rg_w1;
            if (s_axis_tvalid && s_axis_tready) begin
                mem[wb[AW-1:0]] <= {s_axis_tuser, s_axis_tdata};
                wb <= wb_n; wg <= wb_n ^ (wb_n >> 1);
            end
        end
    always @(posedge m_axis_aclk)
        if (!m_axis_aresetn) begin rb <= 0; rg <= 0; wg_r1 <= 0; wg_r2 <= 0; end
        else begin
            wg_r1 <= wg; wg_r2 <= wg_r1;
            if (m_axis_tvalid && m_axis_tready) begin rb <= rb_n; rg <= rb_n ^ (rb_n >> 1); end
        end
endmodule
"""


# ---------------------------------------------------------------- el top del banco
def pars_banco(S) -> dict:
    """Parámetros de cada bloque en el banco: los de sistema.yaml y, encima, prueba.parametros («celda.PAR»)."""
    out = {n: dict(b["parametros"]) for n, b in list(S["celdas"].items()) + list(S["adaptadores"].items())}
    for k, v in ((S["y"].get("prueba") or {}).get("parametros") or {}).items():
        c, p = k.split(".")
        out[c][p] = v
    return out


def top_banco(S) -> tuple[str, dict]:
    """Verilog del top del banco y su descripción (puertos que ve el banco). Los AXI4-Lite de cada celda salen como
    <celda>_s_axi_*; los flujos que no se conectan, como <celda>_<interfaz>_t*; los conduits sueltos, como
    <celda>_<conduit>; las interrupciones, como <celda>_<irq>."""
    pr = S["y"].get("prueba") or {}
    bucle = {k: v for k, v in (pr.get("bucle") or {}).items()}
    pars = pars_banco(S)
    P, W, I = ["    input  wire aclk", "    input  wire aresetn"], [], []
    for r in S["relojes"]:
        P += [f"    input  wire {r}", f"    input  wire {r}_aresetn"]
    desc = {"relojes": {r: S["relojes"][r].get("banco_ns", 13) for r in S["relojes"]}, "celdas": {}, "flujos": {},
            "conduits": {}, "irqs": [], "top": f"{S['nombre']}_banco"}
    conectado = {}
    for k, (a, b) in enumerate(S["conexiones"]):
        f = flujo(S, a)
        w = f"f{k}"
        W += [f"    wire [{f['dw'] - 1}:0] {w}_tdata;", f"    wire {w}_tvalid, {w}_tready;"]
        if f["uw"]:
            W.append(f"    wire [{f['uw'] - 1}:0] {w}_tuser;")
        conectado[a] = conectado[b] = w
    hilo = {}
    for k, (a, b) in enumerate(S["hilos"]):
        ca, pa = a.split("/")
        wd = bloque(S, ca)["puertos"][pa][1]
        W.append(f"    wire [{wd - 1}:0] h{k};")
        hilo[a] = hilo[b] = f"h{k}"
    for x, y_ in bucle.items():
        ca, pa = y_.split("/")
        wd = bloque(S, ca)["puertos"][pa][1]
        W.append(f"    wire [{wd - 1}:0] b_{ca}_{pa};")

    def flujo_pines(nombre, b, pin, f, conex):
        out = []
        for s, wd in (("tdata", f["dw"]), ("tvalid", 1), ("tready", 1), ("tuser", f["uw"]), ("tlast", 1)):
            if s == "tuser" and not wd:
                continue
            if s == "tlast" and not f["last"]:
                continue
            port = f"{pin}_{s}"
            if conex and s != "tlast":
                out.append(f".{port}({conex}_{s})")
            else:
                ext = f"{nombre}_{pin}_{s}"
                di = b["puertos"][port][0]
                P.append(f"    {di:6s} wire [{wd - 1}:0] {ext}" if wd > 1 else f"    {di:6s} wire {ext}")
                out.append(f".{port}({ext})")
        if not conex:
            desc["flujos"][f"{nombre}/{pin}"] = {"modo": f["modo"], "dw": f["dw"], "uw": f["uw"], "last": f["last"],
                                                 "prefijo": f"{nombre}_{pin}", "reloj": f.get("reloj")}
        return out

    for nombre, c in S["celdas"].items():
        cx = []
        for pt, (di, wd) in c["puertos"].items():
            if pt.startswith("s_axi_"):
                ext = f"{nombre}_{pt}"
                P.append(f"    {di:6s} wire [{wd - 1}:0] {ext}" if wd > 1 else f"    {di:6s} wire {ext}")
                cx.append(f".{pt}({ext})")
        cx += [".aclk(aclk)", ".aresetn(aresetn)"]
        for rc, rr in c["relojes_ip"]:
            rs = c["relojes"].get(rc)
            if rs is None:
                raise ErrorSistema(f"{nombre}: falta a qué reloj del sistema va {rc} (relojes: {{{rc}: …}})")
            cx += [f".{rc}({rs})", f".{rr}({rs}_aresetn)"]
        for pin, f in c["flujos"].items():
            f = dict(f, reloj=next((c["relojes"].get(i["reloj"]) for i in c["doc"]["interfaces"]["axi"]
                                    if i["nombre"] == pin and i.get("reloj")), None))
            cx += flujo_pines(nombre, c, pin, f, conectado.get(f"{nombre}/{pin}"))
        for cd in c["conduits"]:
            di, wd = c["puertos"][cd]
            ruta = f"{nombre}/{cd}"
            if ruta in hilo:
                cx.append(f".{cd}({hilo[ruta]})")
            elif ruta in bucle:
                ca, pa = bucle[ruta].split("/")
                cx.append(f".{cd}(b_{ca}_{pa})")
            elif ruta in bucle.values():
                cx.append(f".{cd}(b_{nombre}_{cd})")
                P.append(f"    output wire [{wd - 1}:0] {nombre}_{cd}" if wd > 1 else f"    output wire {nombre}_{cd}")
                W.append(f"    assign {nombre}_{cd} = b_{nombre}_{cd};")
                desc["conduits"][ruta] = {"dir": di, "ancho": wd, "puerto": f"{nombre}_{cd}"}
            else:
                P.append(f"    {di:6s} wire [{wd - 1}:0] {nombre}_{cd}" if wd > 1 else f"    {di:6s} wire {nombre}_{cd}")
                cx.append(f".{cd}({nombre}_{cd})")
                desc["conduits"][ruta] = {"dir": di, "ancho": wd, "puerto": f"{nombre}_{cd}"}
        for i in c["irqs"]:
            P.append(f"    output wire {nombre}_{i}")
            cx.append(f".{i}({nombre}_{i})")
            desc["irqs"].append(f"{nombre}/{i}")
        pp = ", ".join(f".{k}({v})" for k, v in pars[nombre].items())
        I.append(f"    {c['modulo']} {'#(' + pp + ') ' if pp else ''}{nombre} (\n        " + ",\n        ".join(cx) +
                 "\n    );")
        desc["celdas"][nombre] = {"doc": str(c["dir"] / "ip" / "doc" / "ip.json"), "id": c["doc"]["id"]}
    for nombre, a in S["adaptadores"].items():
        cx = []
        if a["tipo"] == "cdc":
            de = a["de"]
            cx += [f".s_axis_aclk({de})", f".s_axis_aresetn({de}_aresetn)", ".m_axis_aclk(aclk)",
                   ".m_axis_aresetn(aresetn)"]
        else:
            cx += [".aclk(aclk)", ".aresetn(aresetn)"]
        for pin, f in a["flujos"].items():
            f = dict(f, reloj=a.get("de") if a["tipo"] == "cdc" and pin == "s_axis" else None)
            cx += flujo_pines(nombre, a, pin, f, conectado.get(f"{nombre}/{pin}"))
            if a["tipo"] == "cdc" and not f["uw"]:
                pass
        for pt, (di, wd) in a["puertos"].items():
            if pt in ("aclk", "aresetn") or re.match(r"[sm]_axis", pt):
                continue
            ruta = f"{nombre}/{pt}"
            if ruta in hilo:
                cx.append(f".{pt}({hilo[ruta]})")
            else:
                P.append(f"    {di:6s} wire [{wd - 1}:0] {nombre}_{pt}" if wd > 1 else f"    {di:6s} wire {nombre}_{pt}")
                cx.append(f".{pt}({nombre}_{pt})")
        pp = dict(pars[nombre])
        if a["tipo"] == "cdc":
            pp = {"DW": a["ancho"], "UW": max(1, a.get("usuario", 0)), "AW": (a.get("profundidad", 16) - 1).bit_length()}
            if not a.get("usuario"):
                cx += [".s_axis_tuser(1'b0)", ".m_axis_tuser()"]
        pps = ", ".join(f".{k}({v})" for k, v in pp.items())
        I.append(f"    {a['modulo']} {'#(' + pps + ') ' if pps else ''}{nombre} (\n        " + ",\n        ".join(cx) +
                 "\n    );")
    v = ["// GENERADO por herramientas/sistema.py desde sistema.yaml: el banco de la cadena, no va a Vivado.",
         "`timescale 1ns/1ps", f"module {desc['top']} (", ",\n".join(P), ");", *W, *I, "endmodule", ""]
    return "\n".join(v), desc


def fuentes_banco(S, dir_b: Path) -> list[Path]:
    vistos, out = set(), []
    for c in S["celdas"].values():
        for f in c["rtl"]:
            r = f.resolve()
            if r not in vistos:
                vistos.add(r)
                out.append(r)
        for f in c["datos"]:
            shutil.copy(f, dir_b / f.name)
    textos = {}
    for a in S["adaptadores"].values():
        textos[a["modulo"]] = a["texto"]
    for m, t in textos.items():
        f = dir_b / f"{m}.v"
        f.write_text(t, encoding="utf-8")
        out.append(f)
    return out


_LANZA = """
import json, sys, os
a = json.loads(sys.argv[1])
sys.path[:0] = a["rutas"]
from cocotb_tools.runner import get_runner
r = get_runner("icarus")
r.build(sources=a["fuentes"], hdl_toplevel=a["top"], build_dir=a["dir"], timescale=("1ns", "1ps"), always=True)
r.test(hdl_toplevel=a["top"], test_module="sistema_banco", build_dir=a["dir"], test_dir=a["dir"])
"""


def banco(sdir: Path) -> dict:
    S = carga(sdir)
    dir_b = CONSTR / S["carpeta"] / "banco"
    if dir_b.exists():
        shutil.rmtree(dir_b)
    dir_b.mkdir(parents=True)
    texto, desc = top_banco(S)
    (dir_b / "top.v").write_text(texto, encoding="utf-8")
    desc.update(sistema=str(S["dir"]), prueba=S["y"].get("prueba") or {}, parametros=pars_banco(S))
    (dir_b / "sistema.json").write_text(json.dumps(desc, ensure_ascii=False, indent=1), encoding="utf-8")
    fuentes = fuentes_banco(S, dir_b) + [dir_b / "top.v"]
    orden = [sys.executable, "-c", _LANZA, json.dumps({
        "fuentes": [str(x) for x in fuentes], "top": desc["top"], "dir": str(dir_b),
        "rutas": [str(REPO / "herramientas"), str(S["dir"])]})]
    t0 = time.time()
    p = G.ejecuta(orden, dir_b, 4 * 3600, {"SIS_DESC": str(dir_b / "sistema.json")})
    seg = round(time.time() - t0, 1)
    xml = next(dir_b.rglob("results.xml"), None)
    casos, pas, fal = {}, 0, 0
    if xml:
        import xml.etree.ElementTree as ET
        for caso in ET.parse(xml).getroot().iter("testcase"):
            malo = caso.find("failure") is not None or caso.find("error") is not None
            casos[caso.get("name")] = "falla" if malo else "pasa"
            pas += not malo
            fal += malo
    detalle = json.loads((dir_b / "resultado.json").read_text()) if (dir_b / "resultado.json").exists() else {}
    res = {"sistema": S["carpeta"], "titulo": S["y"].get("titulo"), "fecha": time.time(),
           "celdas": {n: c["diseno"] for n, c in S["celdas"].items()},
           "adaptadores": {n: a["tipo"] for n, a in S["adaptadores"].items()},
           "conexiones": [list(x) for x in S["conexiones"]], "pasan": pas, "fallan": fal, "casos": casos,
           "segundos": seg, **detalle}
    res["pasa"] = bool(pas) and not fal
    if p.memoria_agotada:
        res.update(estado="memoria", error="memoria agotada al simular (tope de 8 GB)")
    elif not xml:
        res["error"] = (p.stdout + p.stderr)[-3000:]
    (EVID / f"{S['clave']}-sistema-banco.json").write_text(json.dumps(res, ensure_ascii=False, indent=1) + "\n",
                                                          encoding="utf-8")
    return res


# ---------------------------------------------------------------- Vivado
def _hz(S, r):
    return S["relojes"][r].get("hz") or round(S["relojes"][r]["mhz"] * 1e6)


def dma_planes(S):
    """El AXI DMA de la cadena: MM2S hacia la entrada y S2MM desde la salida (una de cada como mucho)."""
    if len(S["entradas"]) > 1 or len(S["salidas"]) > 1:
        raise ErrorSistema("de momento, un flujo de entrada y uno de salida por el DMA")
    if not (S["entradas"] or S["salidas"]):
        return None
    d = {"mm2s": None, "s2mm": None}
    if S["entradas"]:
        d["mm2s"] = {"a": S["entradas"][0], "ancho": flujo(S, S["entradas"][0])["dw"]}
    if S["salidas"]:
        f = flujo(S, S["salidas"][0])
        if not f["last"]:
            raise ErrorSistema(f"{S['salidas'][0]}: el S2MM del DMA necesita tlast (un adaptador con «ultimo»)")
        d["s2mm"] = {"de": S["salidas"][0], "ancho": f["dw"]}
    for k in ("mm2s", "s2mm"):
        if d[k] and d[k]["ancho"] not in (8, 16, 32, 64, 128, 256, 512, 1024):
            raise ErrorSistema(f"DMA {k}: tdata de {d[k]['ancho']} bits (el DMA admite 8, 16, 32 … 1024)")
    return d


def externos(S) -> list[dict]:
    """Conduits que salen del diseño como puertos: los que no se unen con «hilos»."""
    unidos = {x for h in S["hilos"] for x in h}
    out = []
    for n, c in S["celdas"].items():
        for cd in c["conduits"]:
            if f"{n}/{cd}" in unidos:
                continue
            di, w = c["puertos"][cd]
            out.append({"celda": n, "pin": cd, "nombre": f"{n}_{cd}", "dir": "I" if di == "input" else "O", "ancho": w})
    return out


def esclavos(S) -> list[tuple[str, str, str]]:
    """(celda, interfaz, rango) de cada esclavo AXI4-Lite en el orden del mapa: las IP en el de «celdas», y el DMA."""
    out = [(n, "s_axi", RANGO_IP) for n in S["celdas"]]
    if dma_planes(S):
        out.append(("dma", "S_AXI_LITE", RANGO_DMA))
    return out


def tcl_sistema(S, sal: Path) -> str:
    y, n = S["y"], S["nombre"]
    dma = dma_planes(S)
    irqs = [f"{c}/{i}" for c, b in S["celdas"].items() for i in b["irqs"]]
    if dma:
        irqs += [x for x, k in (("dma/mm2s_introut", "mm2s"), ("dma/s2mm_introut", "s2mm")) if dma[k]]
    mods = [a for a in S["adaptadores"].values() if a["tipo"] != "cdc"]
    esc = esclavos(S)
    L = ["# GENERADO por herramientas/sistema.py desde sistema.yaml: no editar a mano.",
         f"# {S['carpeta']}: {y.get('titulo', '')}. Diseño de bloques de la KV260 hasta el bitstream y el XSA.",
         "set_param general.maxThreads 4",
         f"set sal {{{sal}}}",
         f"source {{{REPO / 'herramientas' / 'bd_exporta.tcl'}}}",
         f"set f [open $sal/resultado.tsv w]",
         'proc apunta {k v} { global f; puts $f "$k\\t$v"; flush $f }',
         "set t0 [clock milliseconds]",
         f"create_project {n} $sal/proyecto -part {PARTE} -force",
         f"set_property board_part {PLACA} [current_project]",
         "set_property ip_repo_paths [list " + " ".join(f"{{{c['repo']}}}" for c in S["celdas"].values()) +
         "] [current_project]", "update_ip_catalog"]
    for a in mods:
        f = sal / "adaptadores" / f"{a['modulo']}.v"
        L.append(f"add_files -norecurse {{{f}}}")
    L += ["update_compile_order -fileset sources_1", f"create_bd_design {n}",
          "proc une {de args} { foreach a $args { connect_bd_net [get_bd_pins $de] [get_bd_pins $a] } }",
          "proc bus {de a} { connect_bd_intf_net [get_bd_intf_pins $de] [get_bd_intf_pins $a] }",
          "# el procesador con el preajuste de la KV260: M_AXI_HPM0_FPD para los registros, pl_clk0 a 100 MHz",
          "set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]",
          'apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps',
          "set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \\",
          "    CONFIG.PSU__USE__M_AXI_GP1 {0} CONFIG.PSU__USE__M_AXI_GP2 {0} CONFIG.PSU__FPGA_PL0_ENABLE {1} \\",
          f"    CONFIG.PSU__USE__IRQ0 {{{1 if irqs else 0}}} \\"]
    if dma:
        L.append("    CONFIG.PSU__USE__S_AXI_GP2 {1} CONFIG.PSU__SAXIGP2__DATA_WIDTH {128} \\")
    L += ["    CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps",
          "create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_pl",
          "une ps/pl_clk0 rst_pl/slowest_sync_clk ps/maxihpm0_fpd_aclk",
          "une ps/pl_resetn0 rst_pl/ext_reset_in",
          "# los registros de todas las IP (y del DMA) en un SmartConnect",
          "set smc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc]",
          f"set_property -dict [list CONFIG.NUM_SI {{1}} CONFIG.NUM_MI {{{len(esc)}}}] $smc",
          "bus ps/M_AXI_HPM0_FPD smc/S00_AXI", "une ps/pl_clk0 smc/aclk", "une rst_pl/interconnect_aresetn smc/aresetn"]
    for r in S["relojes"]:
        L += [f"# el reloj {r} entra por una patilla, con su reset sincronizado",
              f"create_bd_port -dir I -type clk -freq_hz {_hz(S, r)} {r}",
              f"create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_{r}",
              f"connect_bd_net [get_bd_ports {r}] [get_bd_pins rst_{r}/slowest_sync_clk]",
              f"une ps/pl_resetn0 rst_{r}/ext_reset_in"]
    L.append("# las IP del libro")
    for nombre, c in S["celdas"].items():
        L.append(f"create_bd_cell -type ip -vlnv {c['vlnv']} {nombre}")
        if c["parametros"]:
            L.append("set_property -dict [list " + " ".join(f"CONFIG.{k} {{{v}}}" for k, v in c["parametros"].items())
                     + f"] [get_bd_cells {nombre}]")
        L += [f"une ps/pl_clk0 {nombre}/aclk", f"une rst_pl/peripheral_aresetn {nombre}/aresetn"]
        for rc, rr in c["relojes_ip"]:
            rs = c["relojes"][rc]
            L += [f"connect_bd_net [get_bd_ports {rs}] [get_bd_pins {nombre}/{rc}]",
                  f"une rst_{rs}/peripheral_aresetn {nombre}/{rr}"]
    if S["adaptadores"]:
        L.append("# los adaptadores")
    for nombre, a in S["adaptadores"].items():
        if a["tipo"] == "cdc":
            L += [f"set c [create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo {nombre}]",
                  f"set_property -dict [list CONFIG.IS_ACLK_ASYNC {{1}} CONFIG.FIFO_DEPTH {{{a.get('profundidad', 16)}}} "
                  f"CONFIG.TDATA_NUM_BYTES {{{a['ancho'] // 8}}} CONFIG.TUSER_WIDTH {{{a.get('usuario', 0)}}}] $c",
                  f"connect_bd_net [get_bd_ports {a['de']}] [get_bd_pins {nombre}/s_axis_aclk]",
                  f"une rst_{a['de']}/peripheral_aresetn {nombre}/s_axis_aresetn",
                  f"une ps/pl_clk0 {nombre}/m_axis_aclk"]
        else:
            L += [f"create_bd_cell -type module -reference {a['modulo']} {nombre}"]
            if a["parametros"]:
                L.append("set_property -dict [list " + " ".join(f"CONFIG.{k} {{{v}}}" for k, v in a["parametros"].items())
                         + f"] [get_bd_cells {nombre}]")
            L += [f"une ps/pl_clk0 {nombre}/aclk", f"une rst_pl/peripheral_aresetn {nombre}/aresetn"]

    def pin_bd(ruta):
        c, p = ruta.split("/")
        if c in S["adaptadores"] and S["adaptadores"][c]["tipo"] == "cdc":
            return f"{c}/{p.upper()}"
        return ruta
    L.append("# los flujos entre IP")
    for a, b in S["conexiones"]:
        L.append(f"bus {pin_bd(a)} {pin_bd(b)}")
    for a, b in S["hilos"]:
        L.append(f"une {a} {b}")
    if dma:
        L += ["# el AXI DMA (PG021), sin scatter-gather, y su camino a la DDR por S_AXI_HP0_FPD",
              "set d [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma]",
              "set_property -dict [list CONFIG.c_include_sg {0} CONFIG.c_sg_length_width {23} \\",
              f"    CONFIG.c_include_mm2s {{{1 if dma['mm2s'] else 0}}} CONFIG.c_include_s2mm {{{1 if dma['s2mm'] else 0}}} \\"]
        if dma["mm2s"]:
            w = dma["mm2s"]["ancho"]
            L.append(f"    CONFIG.c_m_axis_mm2s_tdata_width {{{w}}} CONFIG.c_m_axi_mm2s_data_width {{{max(64, w)}}} "
                     "CONFIG.c_mm2s_burst_size {16} \\")
        if dma["s2mm"]:
            w = dma["s2mm"]["ancho"]
            L.append(f"    CONFIG.c_s_axis_s2mm_tdata_width {{{w}}} CONFIG.c_m_axi_s2mm_data_width {{{max(64, w)}}} "
                     "CONFIG.c_s2mm_burst_size {16} \\")
        n_hp = int(bool(dma["mm2s"])) + int(bool(dma["s2mm"]))
        L += ["] $d", "set h [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc_hp]",
              f"set_property -dict [list CONFIG.NUM_SI {{{n_hp}}} CONFIG.NUM_MI {{1}}] $h",
              "bus smc_hp/M00_AXI ps/S_AXI_HP0_FPD",
              "une ps/pl_clk0 dma/s_axi_lite_aclk smc_hp/aclk ps/saxihp0_fpd_aclk",
              "une rst_pl/peripheral_aresetn dma/axi_resetn", "une rst_pl/interconnect_aresetn smc_hp/aresetn"]
        k = 0
        if dma["mm2s"]:
            L += [f"bus dma/M_AXI_MM2S smc_hp/S{k:02d}_AXI", "une ps/pl_clk0 dma/m_axi_mm2s_aclk",
                  f"bus dma/M_AXIS_MM2S {pin_bd(dma['mm2s']['a'])}"]
            k += 1
        if dma["s2mm"]:
            L += [f"bus dma/M_AXI_S2MM smc_hp/S{k:02d}_AXI", "une ps/pl_clk0 dma/m_axi_s2mm_aclk",
                  f"bus {pin_bd(dma['s2mm']['de'])} dma/S_AXIS_S2MM"]
    L.append("# el bus de registros: un esclavo por salida del SmartConnect")
    for k, (c, i, _) in enumerate(esc):
        L.append(f"bus smc/M{k:02d}_AXI {c}/{i}")
    ext = externos(S)
    if ext:
        L.append("# los conduits que salen a las patillas")
    for e in ext:
        rng = f" -from {e['ancho'] - 1} -to 0" if e["ancho"] > 1 else ""
        L.append(f"create_bd_port -dir {e['dir']}{rng} {e['nombre']}")
        if e["dir"] == "I":
            L.append(f"connect_bd_net [get_bd_ports {e['nombre']}] [get_bd_pins {e['celda']}/{e['pin']}]")
        else:
            L.append(f"connect_bd_net [get_bd_pins {e['celda']}/{e['pin']}] [get_bd_ports {e['nombre']}]")
    if irqs:
        L += ["# las interrupciones, juntas, a pl_ps_irq0",
              "set i [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq]",
              f"set_property CONFIG.NUM_PORTS {{{len(irqs)}}} $i"]
        L += [f"une {x} irq/In{k}" for k, x in enumerate(irqs)]
        L.append("une irq/dout ps/pl_ps_irq0")
    L += ["# el mapa de direcciones: cada esclavo en su ventana de 64 KiB, en el orden de las celdas",
          ]
    for k, (c, i, rg) in enumerate(esc):
        L.append(f"assign_bd_address -offset 0x{BASE + k * PASO:08X} -range {rg} -target_address_space "
                 f"[get_bd_addr_spaces ps/Data] [get_bd_addr_segs {c}/{i}/*]")
    L.append("assign_bd_address   ;# lo que queda: los maestros del DMA ven la DDR")
    L += ["set ok [expr {[catch {validate_bd_design} m] == 0}]", "apunta validado $ok",
          "if {!$ok} { apunta error_valida $m }",
          f"bd_exporta $sal/bd.json sistema {{{y.get('titulo', n)}}}",
          "foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data]] {",
          '    apunta direccion "[get_property NAME $s]|[get_property OFFSET $s]|[get_property RANGE $s]"', "}",
          "foreach m [get_msg_config -count -severity {CRITICAL WARNING}] { apunta criticos $m }",
          "save_bd_design", "apunta s_bd [expr {([clock milliseconds] - $t0) / 1000.0}]",
          "if {!$ok} { close $f; exit 1 }",
          "# envoltorio, restricciones, síntesis, implementación (-jobs 1), bitstream y XSA",
          f"set bd [get_files {n}.bd]", "make_wrapper -files $bd -top",
          f"add_files -norecurse $sal/proyecto/{n}.gen/sources_1/bd/{n}/hdl/{n}_wrapper.v",
          f"add_files -fileset constrs_1 -norecurse $sal/{n}.xdc",
          f"set_property top {n}_wrapper [current_fileset]",
          "set_property STEPS.WRITE_BITSTREAM.TCL.PRE [file join $sal antes_bitstream.tcl] [get_runs impl_1]",
          "set t1 [clock milliseconds]",
          "launch_runs impl_1 -to_step write_bitstream -jobs 1", "wait_on_run impl_1",
          "apunta estado_impl [get_property STATUS [get_runs impl_1]]",
          "apunta s_impl [expr {([clock milliseconds] - $t1) / 1000.0}]",
          "open_run impl_1",
          "report_utilization -file $sal/util.txt", "report_utilization -hierarchical -file $sal/util_jerarquia.txt",
          "report_timing_summary -file $sal/tiempos.txt", "report_clocks -file $sal/relojes.txt",
          f"set bit [glob -nocomplain $sal/proyecto/{n}.runs/impl_1/*.bit]",
          f"if {{[llength $bit]}} {{ file copy -force [lindex $bit 0] $sal/{n}.bit }}",
          f"if {{[catch {{write_hw_platform -fixed -include_bit -force $sal/{n}.xsa}} m]}} {{ apunta error_xsa $m }}",
          "apunta fin 1", "close $f"]
    return "\n".join(L) + "\n"


def xdc_sistema(S) -> tuple[str, str]:
    """Restricciones: patillas del Pmod (LVCMOS33) de «patillas»; reloj y grupos asíncronos de cada reloj externo.
    El Tcl previo al bitstream rebaja UCIO-1 (puerto sin patilla) si queda alguno sin asignar."""
    pat = S["y"].get("patillas") or {}
    L = [f"# GENERADO por herramientas/sistema.py desde sistema.yaml ({S['carpeta']})."]
    ext = externos(S)
    sin = []
    for r in S["relojes"]:
        ns = 1e9 / _hz(S, r)
        L += [f"create_clock -period {ns:.3f} -name {r} [get_ports {r}]",
              f"set_clock_groups -asynchronous -group [get_clocks {r}] -group [get_clocks clk_pl_0]"]
        if r not in pat:
            sin.append(r)
        L.append(f"set_property IOSTANDARD LVCMOS33 [get_ports {r}]")
    for e in ext:
        nm = e["nombre"]
        L.append(f"set_property IOSTANDARD LVCMOS33 [get_ports {{{nm}{'[*]' if e['ancho'] > 1 else ''}}}]")
        if e["ancho"] == 1 and nm in pat:
            L.append(f"set_property PACKAGE_PIN {pat[nm]} [get_ports {nm}]")
        elif e["ancho"] > 1 and nm in pat:
            for k, p in enumerate(pat[nm]):
                L.append(f"set_property PACKAGE_PIN {p} [get_ports {{{nm}[{k}]}}]")
        else:
            sin.append(nm)
    for r in S["relojes"]:
        if r in pat:
            L.append(f"set_property PACKAGE_PIN {pat[r]} [get_ports {r}]")
    pre = "# GENERADO por herramientas/sistema.py: antes de write_bitstream\n"
    if sin:
        pre += ("# puertos sin patilla asignada en la KV260 (" + ", ".join(sin) + "): el bitstream se genera igual;\n"
                "# asignarlas al conector queda a verificar en la placa\n"
                "set_property SEVERITY {Warning} [get_drc_checks UCIO-1]\n")
    return "\n".join(L) + "\n", pre


def _uso(util, nombre):
    m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)\s*\|\s*[\d.]+\s*\|\s*[\d.]+\s*\|\s*([\d.]+)\s*\|", util, re.M)
    return {"usado": float(m.group(1)), "disponible": float(m.group(2))} if m else None


def informes(sal: Path) -> dict:
    """Recursos totales y por bloque, WNS/WHS y por reloj (como hdl/22a-registrador-adc/vivado/construir.py)."""
    ev = {}
    if not (sal / "util.txt").exists():
        return ev
    util = (sal / "util.txt").read_text()
    jer = (sal / "util_jerarquia.txt").read_text()
    tiempos = (sal / "tiempos.txt").read_text()
    bloques, cab = {}, None
    for l in jer.splitlines():
        if cab is None and l.startswith("|") and "Total LUTs" in l:
            cab = [c.strip() for c in l.strip("|").split("|")]
            continue
        m = re.match(r"\|     (\w+)\s+\|", l)
        if cab and m:
            fila = dict(zip(cab, [c.strip() for c in l.strip().strip("|").split("|")]))
            bloques[m.group(1)] = {"modulo": fila.get("Module"), "lut": int(fila["Total LUTs"]), "ff": int(fila["FFs"]),
                                   "bram": float(fila.get("RAMB36", 0)) + float(fila.get("RAMB18", 0)) / 2,
                                   "dsp": int(fila.get("DSP Blocks", 0))}
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", tiempos, re.S)
    por_reloj = {}
    sec = tiempos.split("Intra Clock Table")[1] if "Intra Clock Table" in tiempos else ""
    for l in sec.splitlines()[4:40]:
        c = l.split()
        if len(c) >= 6 and re.match(r"-?[\d.]+$", c[1]):
            por_reloj[c[0]] = {"wns_ns": float(c[1]),
                               "whs_ns": float(c[5]) if re.match(r"-?[\d.]+$", c[5]) else None}
    ev.update(lut=_uso(util, "CLB LUTs"), ff=_uso(util, "CLB Registers"), bram=_uso(util, "Block RAM Tile"),
              dsp=_uso(util, "DSPs"), bloques=bloques, wns_ns=float(m.group(1)) if m else None,
              whs_ns=float(m.group(2)) if m else None, por_reloj=por_reloj,
              cumple=bool("All user specified timing constraints are met" in tiempos))
    return ev


def vivado(sdir: Path, solo_tcl=False) -> dict:
    S = carga(sdir)
    sal = CONSTR / S["carpeta"] / "vivado"
    if sal.exists() and not solo_tcl:
        shutil.rmtree(sal)
    (sal / "adaptadores").mkdir(parents=True, exist_ok=True)
    for a in S["adaptadores"].values():
        if a["tipo"] != "cdc":
            (sal / "adaptadores" / f"{a['modulo']}.v").write_text(a["texto"], encoding="utf-8")
    falta = [c["diseno"] for c in S["celdas"].values() if not (c["repo"] / "component.xml").is_file()]
    if falta:
        raise ErrorSistema("faltan IP empaquetadas (herramientas/ip_vivado.py hdl/…): " + ", ".join(falta))
    xdc, pre = xdc_sistema(S)
    (sal / f"{S['nombre']}.xdc").write_text(xdc, encoding="utf-8")
    (sal / "antes_bitstream.tcl").write_text(pre, encoding="utf-8")
    tcl = sal / "sistema.tcl"
    tcl.write_text(tcl_sistema(S, sal), encoding="utf-8")
    copia = S["dir"] / "vivado"
    copia.mkdir(exist_ok=True)
    (copia / "sistema.tcl").write_text(tcl.read_text(encoding="utf-8").replace(str(sal), "<salida>")
                                       .replace(str(REPO), "<repo>"), encoding="utf-8")
    (copia / f"{S['nombre']}.xdc").write_text(xdc, encoding="utf-8")
    if solo_tcl:
        return {"tcl": str(tcl)}
    t0 = time.time()
    p = G.vivado(["-source", tcl], sal, 4 * 3600)
    total = round(time.time() - t0, 1)
    r = {}
    for ln in ((sal / "resultado.tsv").read_text(encoding="utf-8").splitlines() if (sal / "resultado.tsv").exists() else []):
        k, _, v = ln.partition("\t")
        r.setdefault(k, []).append(v)
    ev = {"sistema": S["carpeta"], "titulo": S["y"].get("titulo"), "fecha": time.time(), "vivado": "2024.2",
          "parte": PARTE, "placa": PLACA, "validado": r.get("validado") == ["1"],
          "celdas": {n: {"diseno": c["diseno"], "vlnv": c["vlnv"]} for n, c in S["celdas"].items()},
          "adaptadores": {n: a["tipo"] for n, a in S["adaptadores"].items()},
          "conexiones": [list(x) for x in S["conexiones"]],
          "direcciones": [dict(zip(("segmento", "desplazamiento", "rango"), x.split("|"))) for x in r.get("direccion", [])],
          "avisos_criticos": int(r["criticos"][0]) if r.get("criticos") else 0,
          "s_bd": float(r["s_bd"][0]) if r.get("s_bd") else None,
          "s_impl": float(r["s_impl"][0]) if r.get("s_impl") else None, "segundos_con_espera": total,
          "estado_impl": (r.get("estado_impl") or [None])[0],
          "patillas_sin_asignar": "UCIO-1" in (sal / "antes_bitstream.tcl").read_text()}
    if r.get("error_valida"):
        ev["error_valida"] = r["error_valida"][0][-1500:]
    ev.update(informes(sal))
    n = S["nombre"]
    for ext, k in (("bit", "bitstream_bytes"), ("xsa", "xsa_bytes")):
        f = sal / f"{n}.{ext}"
        ev[k] = f.stat().st_size if f.is_file() else None
    ev["bitstream"] = bool(ev["bitstream_bytes"])
    if p.memoria_agotada:
        ev.update(estado="memoria", error="memoria agotada al sintetizar (tope de 8 GB)")
    elif not r.get("fin"):
        ev["error"] = (p.stdout + p.stderr)[-2000:]
    if (sal / "bd.json").exists():
        shutil.copy(sal / "bd.json", EVID / f"{S['clave']}-sistema-bd.json")
    (EVID / "caminos").mkdir(exist_ok=True)
    for nombre in ("util", "util_jerarquia", "tiempos"):
        if (sal / f"{nombre}.txt").exists():
            shutil.copy(sal / f"{nombre}.txt", EVID / "caminos" / f"{S['clave']}-sistema-{nombre}.txt")
    (EVID / f"{S['clave']}-sistema.json").write_text(json.dumps(ev, ensure_ascii=False, indent=1) + "\n",
                                                    encoding="utf-8")
    return ev


# ---------------------------------------------------------------- software
def direcciones_h(S) -> str:
    """sw/direcciones.h: la base de cada esclavo, leída de la evidencia de Vivado (nada tecleado)."""
    ev = json.loads((EVID / f"{S['clave']}-sistema.json").read_text(encoding="utf-8"))
    L = ["/* GENERADO por herramientas/sistema.py desde evidencia/" + f"{S['clave']}-sistema.json: no editar. */",
         f"#ifndef {S['nombre'].upper()}_DIRECCIONES_H", f"#define {S['nombre'].upper()}_DIRECCIONES_H"]
    for c, i, _ in esclavos(S):
        s = next((d for d in ev["direcciones"] if d["segmento"].startswith(f"SEG_{c}_")), None)
        if s is None:
            raise ErrorSistema(f"{c}: sin dirección en la evidencia de Vivado")
        L.append(f"#define BASE_{c.upper()} {s['desplazamiento']}u   /* {s['rango']} bytes */")
    L += ["#endif", ""]
    return "\n".join(L)


def compila_c(sdir: Path) -> dict:
    S = carga(sdir)
    sw = S["dir"] / "sw"
    (sw / "direcciones.h").write_text(direcciones_h(S), encoding="utf-8")
    inc = sorted({str(c["dir"] / "ip" / "sw") for c in S["celdas"].values()}) + [str(sw), str(REPO / "sistemas" / "comun")]
    res = {}
    for cc, extra in (("gcc", []), ("aarch64-linux-gnu-gcc", [])):
        if not shutil.which(cc):
            res[cc] = "no instalado"
            continue
        orden = [cc, "-std=c99", "-Wall", "-Wextra", "-Werror", "-fsyntax-only", *[f"-I{i}" for i in inc],
                 str(sw / "main.c")]
        p = subprocess.run(orden, capture_output=True, text=True)
        res[cc] = "compila" if p.returncode == 0 else p.stderr[-1500:]
    f = EVID / f"{S['clave']}-sistema.json"
    ev = json.loads(f.read_text(encoding="utf-8"))
    ev["c"] = {"orden": "gcc -std=c99 -Wall -Wextra -Werror -fsyntax-only sw/main.c", **res}
    f.write_text(json.dumps(ev, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return res


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.split("----")[0])
        return 0
    sdir = REPO / argv[0]
    try:
        if "--banco" in argv:
            r = banco(sdir)
            print(f"{sdir.name}: banco {'PASA' if r['pasa'] else 'NO pasa'} {r['casos']} ({r['segundos']} s)"
                  + (f"\n{r.get('error', '')[-2000:]}" if r.get("error") else ""))
            if not r["pasa"]:
                return 1
        if "--vivado" in argv or "--tcl" in argv:
            ev = vivado(sdir, solo_tcl="--tcl" in argv and "--vivado" not in argv)
            print(f"{sdir.name}: " + json.dumps({k: ev.get(k) for k in ("validado", "bitstream", "wns_ns", "lut", "ff",
                                                                         "bram", "dsp", "s_impl", "error_valida",
                                                                         "error", "tcl")}, ensure_ascii=False)[:3000])
        if "--c" in argv:
            print(f"{sdir.name}: C {compila_c(sdir)}")
    except ErrorSistema as e:
        print(f"{sdir.name}: ERROR {e}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
