"""21a-pwm-axil: genera desde registros.yaml todo lo que depende del mapa.

Salidas (no se editan a mano; se regeneran con «python genera.py»):
  rtl/pwm_regs.v          esclavo AXI4-Lite con los registros y sus puertos
  sw/pwm_regs.h           cabecera C: desplazamientos, posiciones y máscaras
  doc/registros.html      la tabla del mapa para la documentación
  ipxact/pwm_axil.xml     el mapa en IP-XACT (IEEE 1685-2014)
  vivado/registros.tcl    el mapa para el empaquetador de Vivado (ipx::)
El componente de Platform Designer (quartus/pwm_axil_hw.tcl) y el envoltorio de
LiteX (litex/pwm.py) no llevan el mapa: solo la interfaz, y se escriben a mano.
Uso: python genera.py            escribe los ficheros
     python genera.py --compara  dice si alguno no coincide con el YAML
"""
import sys
from pathlib import Path

import yaml

AQUI = Path(__file__).resolve().parent
ACCESOS = {"rw", "ro", "w1c", "const"}


# ------------------------------------------------------------------ lectura
def lee(ruta=AQUI / "registros.yaml"):
    """Mapa normalizado: cada registro con su lista de campos (lsb, msb)."""
    d = yaml.safe_load(Path(ruta).read_text(encoding="utf-8"))
    regs, vistos = [], set()
    for r in d["registros"]:
        campos = r.get("campos") or [{"nombre": "VALOR", "bits": "31:0",
                                      "acceso": r["acceso"],
                                      "reset": r.get("reset", 0),
                                      "descripcion": r["descripcion"]}]
        ocupados = 0
        for c in campos:
            hi, _, lo = str(c["bits"]).partition(":")
            c["msb"], c["lsb"] = int(hi), int(lo or hi)
            c["ancho"] = c["msb"] - c["lsb"] + 1
            c.setdefault("reset", 0)
            assert c["acceso"] in ACCESOS, c
            assert 0 <= c["lsb"] <= c["msb"] < 32, c
            m = ((1 << c["ancho"]) - 1) << c["lsb"]
            assert not ocupados & m, f"campos solapados en {r['nombre']}"
            assert c["reset"] < (1 << c["ancho"]), c
            ocupados |= m
        assert r["desp"] % 4 == 0 and r["desp"] not in vistos, r
        assert r["desp"] < (1 << d["ancho_direccion"]), r
        vistos.add(r["desp"])
        regs.append({"nombre": r["nombre"], "desp": r["desp"],
                     "descripcion": r["descripcion"], "campos": campos})
    d["registros"] = sorted(regs, key=lambda r: r["desp"])
    return d


def sp(n):
    return " " * n


def num(r, aw):
    """Número de registro como constante Verilog («4'd3»)."""
    return f"{aw - 2}'d{r['desp'] // 4}"


def senal(r, c):
    """Nombre del puerto Verilog: «ctrl_en», o «periodo» si solo hay VALOR."""
    solo = len(r["campos"]) == 1 and c["nombre"] == "VALOR"
    return (r["nombre"] if solo else f"{r['nombre']}_{c['nombre']}").lower()


def rango(c):
    return f"[{c['ancho'] - 1}:0] " if c["ancho"] > 1 else ""


def reset_reg(r):
    return sum(c["reset"] << c["lsb"] for c in r["campos"])


# ------------------------------------------------------------------ Verilog
def verilog(d):
    aw, n = d["ancho_direccion"], d["nombre"]
    regs = d["registros"]
    puertos, decl = [], []
    for r in regs:
        for c in r["campos"]:
            s, w = senal(r, c), rango(c)
            if c["acceso"] == "rw":
                puertos.append(f"    output reg  {w}{s},")
            elif c["acceso"] == "ro":
                puertos.append(f"    input  wire {w}{s},")
            elif c["acceso"] == "w1c":
                puertos.append(f"    input  wire {w}{s}_set,")
                puertos.append(f"    output reg  {w}{s},")
    puertos[-1] = puertos[-1].rstrip(",")
    L = [f"// GENERADO por genera.py desde registros.yaml: no editar a mano.",
         f"// Registros de {n}: esclavo AXI4-Lite de 32 bits, {1 << aw} bytes.",
         "// AW y W en cualquier orden; lectura registrada; SLVERR fuera",
         "// del mapa.",
         f"module {n}_regs (",
         "    input  wire          clk,",
         "    input  wire          rst,              // síncrono, alto",
         f"    input  wire [{aw - 1}:0]    s_axi_awaddr,",
         "    input  wire          s_axi_awvalid,",
         "    output wire          s_axi_awready,",
         "    input  wire [31:0]   s_axi_wdata,",
         "    input  wire [3:0]    s_axi_wstrb,",
         "    input  wire          s_axi_wvalid,",
         "    output wire          s_axi_wready,",
         "    output reg  [1:0]    s_axi_bresp,",
         "    output reg           s_axi_bvalid,",
         "    input  wire          s_axi_bready,",
         f"    input  wire [{aw - 1}:0]    s_axi_araddr,",
         "    input  wire          s_axi_arvalid,",
         "    output wire          s_axi_arready,",
         "    output reg  [31:0]   s_axi_rdata,",
         "    output reg  [1:0]    s_axi_rresp,",
         "    output reg           s_axi_rvalid,",
         "    input  wire          s_axi_rready,",
         "    // campos: rw salen, ro entran, w1c entran como _set y salen",
         *puertos,
         ");",
         "    localparam OKAY = 2'b00, SLVERR = 2'b10;",
         "    // ---- escritura: se guardan AW y W; con los dos, se escribe",
         "    reg          aw_ok, w_ok;",
         f"    reg [{aw - 3}:0]    aw_reg;              // número de registro",
         "    reg [31:0]   w_dato;",
         "    reg [3:0]    w_strb;",
         "    assign s_axi_awready = ~aw_ok & ~s_axi_bvalid;",
         "    assign s_axi_wready  = ~w_ok  & ~s_axi_bvalid;",
         "    wire escribe = aw_ok & w_ok & ~s_axi_bvalid;",
         "    wire [31:0] m = {{8{w_strb[3]}}, {8{w_strb[2]}},",
         "                     {8{w_strb[1]}}, {8{w_strb[0]}}};",
         "    // dato nuevo de cada byte habilitado, y bits que borra un w1c",
         "    wire [31:0] wm = w_dato & m;",
         "    always @(posedge clk) begin",
         "        if (rst) begin",
         "            aw_ok <= 1'b0; w_ok <= 1'b0;",
         "            s_axi_bvalid <= 1'b0; s_axi_bresp <= OKAY;"]
    for r in regs:
        for c in r["campos"]:
            if c["acceso"] in ("rw", "w1c"):
                s, w = senal(r, c), c["ancho"]
                L.append(f"            {s} <= {w}'d{c['reset']};")
    L += ["        end else begin",
          "            if (s_axi_awvalid & s_axi_awready) begin",
          f"                aw_ok <= 1'b1; aw_reg <= s_axi_awaddr[{aw - 1}:2];",
          "            end",
          "            if (s_axi_wvalid & s_axi_wready) begin",
          "                w_ok <= 1'b1; w_dato <= s_axi_wdata;",
          "                w_strb <= s_axi_wstrb;",
          "            end",
          "            if (escribe) begin",
          "                aw_ok <= 1'b0; w_ok <= 1'b0;",
          "                s_axi_bvalid <= 1'b1; s_axi_bresp <= OKAY;",
          "                case (aw_reg)"]
    for r in regs:
        cuerpo = []
        for c in r["campos"]:
            s, hi, lo = senal(r, c), c["msb"], c["lsb"]
            b = f"[{hi}:{lo}]" if hi != lo else f"[{lo}]"
            if c["acceso"] == "rw":
                cuerpo.append(f"{s} <= ({s} & ~m{b}) | wm{b};")
            elif c["acceso"] == "w1c":
                cuerpo.append(f"{s} <= {s} & ~wm{b};")
        if cuerpo:
            L.append(f"{sp(20)}{num(r, aw)}: begin   // {r['nombre']}")
            L += [f"                        {x}" for x in cuerpo]
            L.append("                    end")
        else:
            L.append(f"{sp(20)}{num(r, aw)}: ;   // {r['nombre']}: no se escribe")
    L += ["                    default: s_axi_bresp <= SLVERR;",
          "                endcase",
          "            end else if (s_axi_bvalid & s_axi_bready) begin",
          "                s_axi_bvalid <= 1'b0;",
          "            end",
          "            // el núcleo pone a 1 después: gana a un borrado simultáneo"]
    for r in regs:
        for c in r["campos"]:
            if c["acceso"] == "w1c":
                s = senal(r, c)
                L.append(f"            {s} <= {s} | {s}_set;" if c["ancho"] > 1 else
                         f"            if ({s}_set) {s} <= 1'b1;")
    L += ["        end",
          "    end",
          "",
          "    // ---- lectura: AR se acepta si R está libre; dato en el flanco",
          "    assign s_axi_arready = ~s_axi_rvalid;",
          "    always @(posedge clk) begin",
          "        if (rst) begin",
          "            s_axi_rvalid <= 1'b0; s_axi_rdata <= 0;",
          "            s_axi_rresp <= OKAY;",
          "        end else if (s_axi_arvalid & s_axi_arready) begin",
          "            s_axi_rvalid <= 1'b1; s_axi_rresp <= OKAY;",
          f"            case (s_axi_araddr[{aw - 1}:2])"]
    for r in regs:
        trozos, pos = [], 32
        for c in sorted(r["campos"], key=lambda c: -c["msb"]):
            if pos - 1 > c["msb"]:
                trozos.append(f"{pos - 1 - c['msb']}'d0")
            if c["acceso"] == "const":
                trozos.append(f"{c['ancho']}'h{c['reset']:X}")
            else:
                trozos.append(senal(r, c))
            pos = c["lsb"]
        if pos > 0:
            trozos.append(f"{pos}'d0")
        valor = trozos[0] if len(trozos) == 1 else "{" + ", ".join(trozos) + "}"
        linea = f"{sp(16)}{num(r, aw)}: s_axi_rdata <= {valor};"
        if len(linea) > 84:
            linea = (f"{sp(16)}{num(r, aw)}: s_axi_rdata <= {{\n{sp(20)}"
                     + ", ".join(trozos) + "};")
        L.append(linea)
    L += ["                default: begin",
          "                    s_axi_rdata <= 0; s_axi_rresp <= SLVERR;",
          "                end",
          "            endcase",
          "        end else if (s_axi_rready) begin",
          "            s_axi_rvalid <= 1'b0;",
          "        end",
          "    end",
          "endmodule"]
    return "\n".join(L) + "\n"


# ------------------------------------------------------------------ C
def cabecera_c(d):
    n = d["nombre"].upper()
    L = ["/* GENERADO por genera.py desde registros.yaml: no editar a mano. */",
         f"#ifndef {n}_REGS_H", f"#define {n}_REGS_H", "#include <stdint.h>", "",
         f"#define {n}_TAMANO 0x{1 << d['ancho_direccion']:02X}u", ""]
    for r in d["registros"]:
        p = f"{n}_{r['nombre']}"
        L.append(f"/* {r['nombre']}: {r['descripcion']} */")
        L.append(f"#define {p}_OFS 0x{r['desp']:02X}u")
        if reset_reg(r):
            L.append(f"#define {p}_RESET 0x{reset_reg(r):08X}u")
        for c in r["campos"]:
            solo = len(r["campos"]) == 1 and c["nombre"] == "VALOR"
            if solo and c["ancho"] == 32:
                continue
            q = f"{p}_{c['nombre']}"
            msk = ((1 << c["ancho"]) - 1) << c["lsb"]
            L.append(f"#define {q}_POS {c['lsb']}u")
            L.append(f"#define {q}_MSK 0x{msk:08X}u")
        L.append("")
    L += ["/* acceso: base es la dirección del periférico para el procesador */",
          f"#define {n}_REG(base, ofs) \\",
          "    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))",
          f"#define {n}_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)",
          f"#define {n}_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)",
          "", "#endif", ""]
    return "\n".join(L)


# ------------------------------------------------------------------ HTML
def documentacion(d):
    nomacc = {"rw": "lectura y escritura", "ro": "solo lectura",
              "w1c": "escribir 1 borra", "const": "constante"}
    filas = []
    for r in d["registros"]:
        for k, c in enumerate(r["campos"]):
            bits = f"{c['msb']}:{c['lsb']}" if c["ancho"] > 1 else str(c["lsb"])
            cab = (f"<td>0x{r['desp']:02X}</td><td>{r['nombre']}</td>" if k == 0
                   else "<td></td><td></td>")
            filas.append(f"<tr>{cab}<td>{c['nombre']}</td><td>{bits}</td>"
                         f"<td>{nomacc[c['acceso']]}</td><td>0x{c['reset']:X}</td>"
                         f"<td>{c['descripcion']}</td></tr>")
    n = d["nombre"]
    return ("<!doctype html>\n"
            "<!-- GENERADO por genera.py desde registros.yaml -->\n"
            '<html lang="es"><head><meta charset="utf-8">'
            f"<title>{n}: mapa de registros</title></head><body>\n"
            f"<h1>{n}: mapa de registros</h1>\n<p>{d['descripcion']}</p>\n"
            "<table border=\"1\"><tr><th>Desp.</th><th>Registro</th><th>Campo</th>"
            "<th>Bits</th><th>Acceso</th><th>Reset</th><th>Qué hace</th></tr>\n"
            + "\n".join(filas) + "\n</table></body></html>\n")


# ------------------------------------------------------------------ IP-XACT
def ipxact(d):
    ns = "http://www.accellera.org/XMLSchema/IPXACT/1685-2014"
    acceso = {"rw": "read-write", "ro": "read-only", "w1c": "read-write",
              "const": "read-only"}
    L = ['<?xml version="1.0" encoding="UTF-8"?>',
         "<!-- GENERADO por genera.py desde registros.yaml: el mapa -->",
         "<ipxact:component", f'    xmlns:ipxact="{ns}">',
         "  <ipxact:vendor>libro-fpga</ipxact:vendor>",
         "  <ipxact:library>libro</ipxact:library>",
         f"  <ipxact:name>{d['nombre']}_axil</ipxact:name>",
         "  <ipxact:version>1.0</ipxact:version>",
         "  <ipxact:memoryMaps>", "    <ipxact:memoryMap>",
         "      <ipxact:name>s_axi</ipxact:name>", "      <ipxact:addressBlock>",
         "        <ipxact:name>registros</ipxact:name>",
         "        <ipxact:baseAddress>0</ipxact:baseAddress>",
         f"        <ipxact:range>{1 << d['ancho_direccion']}</ipxact:range>",
         "        <ipxact:width>32</ipxact:width>"]
    for r in d["registros"]:
        L += ["        <ipxact:register>",
              f"          <ipxact:name>{r['nombre']}</ipxact:name>",
              f"          <ipxact:addressOffset>'h{r['desp']:X}"
              "</ipxact:addressOffset>",
              "          <ipxact:size>32</ipxact:size>"]
        for c in r["campos"]:
            L += ["          <ipxact:field>",
                  f"            <ipxact:name>{c['nombre']}</ipxact:name>",
                  f"            <ipxact:bitOffset>{c['lsb']}</ipxact:bitOffset>"]
            if c["acceso"] != "ro":
                L += ["            <ipxact:resets><ipxact:reset>",
                      f"              <ipxact:value>'h{c['reset']:X}"
                      "</ipxact:value>",
                      "            </ipxact:reset></ipxact:resets>"]
            L.append(f"            <ipxact:bitWidth>{c['ancho']}</ipxact:bitWidth>")
            if c["acceso"] in ("ro", "w1c"):
                L.append("            <ipxact:volatile>true</ipxact:volatile>")
            a = acceso[c["acceso"]]
            L.append(f"            <ipxact:access>{a}</ipxact:access>")
            if c["acceso"] == "w1c":
                L.append("            <ipxact:modifiedWriteValue>oneToClear"
                         "</ipxact:modifiedWriteValue>")
            L.append("          </ipxact:field>")
        L.append("        </ipxact:register>")
    L += ["      </ipxact:addressBlock>", "    </ipxact:memoryMap>",
          "  </ipxact:memoryMaps>", "</ipxact:component>", ""]
    return "\n".join(L)


# ------------------------------------------------------------------ Vivado
def tcl_vivado(d):
    """Mapa para el empaquetador de Vivado; lo usa vivado/empaqueta.tcl."""
    acceso = {"rw": "read-write", "ro": "read-only", "w1c": "read-write",
              "const": "read-only"}
    L = ["# GENERADO por genera.py desde registros.yaml: no editar a mano.",
         "# Se ejecuta dentro de vivado/empaqueta.tcl, con el núcleo abierto.",
         "# No se ha ejecutado aquí: comprobar en Vivado.",
         "set nucleo [ipx::current_core]",
         "set mm [ipx::add_memory_map s_axi $nucleo]",
         "set_property slave_memory_map_ref s_axi \\",
         "    [ipx::get_bus_interfaces s_axi -of_objects $nucleo]",
         "set ab [ipx::add_address_block registros $mm]",
         f"set_property range {1 << d['ancho_direccion']} $ab",
         "set_property width 32 $ab"]
    for r in d["registros"]:
        L += [f"set r [ipx::add_register {r['nombre']} $ab]",
              f"set_property address_offset 0x{r['desp']:02X} $r",
              "set_property size 32 $r"]
        for c in r["campos"]:
            L += [f"set c [ipx::add_field {c['nombre']} $r]",
                  f"set_property bit_offset {c['lsb']} $c",
                  f"set_property bit_width {c['ancho']} $c",
                  f"set_property access {acceso[c['acceso']]} $c"]
            if c["acceso"] == "w1c":
                L.append("set_property modified_write_value oneToClear $c")
    return "\n".join(L) + "\n"


SALIDAS = {"rtl/pwm_regs.v": verilog, "sw/pwm_regs.h": cabecera_c,
           "doc/registros.html": documentacion, "ipxact/pwm_axil.xml": ipxact,
           "vivado/registros.tcl": tcl_vivado}


def generados(ruta=AQUI / "registros.yaml"):
    d = lee(ruta)
    return {k: f(d) for k, f in SALIDAS.items()}


def distintos():
    """Ficheros del disco que ya no coinciden con lo que genera el YAML."""
    return [k for k, v in generados().items()
            if not (AQUI / k).is_file()
            or (AQUI / k).read_text(encoding="utf-8") != v]


if __name__ == "__main__":
    if "--compara" in sys.argv:
        malos = distintos()
        print("al día" if not malos else "distintos: " + ", ".join(malos))
        sys.exit(1 if malos else 0)
    for k, v in generados().items():
        (AQUI / k).parent.mkdir(exist_ok=True)
        (AQUI / k).write_text(v, encoding="utf-8")
        print(k)
