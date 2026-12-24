"""Medidas de síntesis del capítulo 2 con yosys y nextpnr: se ejecuta con ~/.venvs/fpga (YoWASP).

Escribe evidencia/02-medidas.json, que lee calculos/cap02.py:
  - luts: LUT que gastan funciones al azar de n entradas en iCE40 (LUT4) y en AMD (LUT6, con MUXF7/F8);
  - suma: frecuencia máxima de un sumador registrado de N bits con nextpnr en iCE40, ECP5 y Gowin;
  - mult: bloques DSP de un multiplicador W × W con signo, y LUT del mismo sin DSP en la ECP5;
  - mem: bloques de BRAM de una memoria de 1024 palabras de W bits en cuatro familias;
  - dist: LUT de AMD que gasta una memoria de D palabras de 16 bits sin BRAM (memoria distribuida).
Uso (desde repo/):  ~/.venvs/fpga/bin/python calculos/cap02_medidas.py [luts suma mult mem]
"""
import json
import random
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "herramientas"))
import banco as B  # noqa: E402

SALIDA = REPO / "evidencia" / "02-medidas.json"
TMP = B.CONSTRUCCION / "02-medidas"


def yosys(verilog: str, orden: str, top: str) -> dict:
    TMP.mkdir(parents=True, exist_ok=True)
    f = TMP / f"{top}.v"
    f.write_text(verilog)
    st = TMP / f"{top}.json"
    p = B._ejecutar(["yowasp-yosys", "-q", "-p", f"read_verilog -sv {f}",
                     "-p", f"{orden} -top {top}; tee -q -o {st} stat -json"], TMP)
    if p.returncode:
        raise RuntimeError(p.stderr[-500:])
    return json.loads(st.read_text())["design"].get("num_cells_by_type", {})


def cuenta(celdas, patron):
    return sum(v for k, v in celdas.items() if re.search(patron, k))


# ---------------------------------------------------------------- funciones al azar
def luts(rng=random.Random(2), repeticiones=6, ns=range(2, 11)):
    r = {"ice40": {}, "xilinx": {}, "xilinx_muxf": {}}
    for n in ns:
        for fam in r:
            r[fam][n] = []
        for k in range(repeticiones):
            tabla = rng.getrandbits(1 << n)
            top = f"f{n}_{k}"
            v = (f"module {top}(input [{n - 1}:0] x, output y);\n"
                 f"  localparam [{(1 << n) - 1}:0] T = {1 << n}'h{tabla:x};\n"
                 f"  assign y = T[x];\nendmodule\n")
            c = yosys(v, "synth_ice40", top)
            r["ice40"][n].append(cuenta(c, r"SB_LUT4"))
            c = yosys(v, "synth_xilinx -family xcup", top)
            r["xilinx"][n].append(cuenta(c, r"^LUT\d"))
            r["xilinx_muxf"][n].append(cuenta(c, r"MUXF"))
    return r


# ---------------------------------------------------------------- sumadores
SUMA = """module suma #(parameter N = 16) (input clk, input [N-1:0] a, b, output reg [N-1:0] s);
  reg [N-1:0] ar, br;
  always @(posedge clk) begin ar <= a; br <= b; s <= ar + br; end
endmodule
"""


def suma(ns=(4, 8, 16, 32, 64, 128)):
    d = TMP / "suma"
    (d / "rtl").mkdir(parents=True, exist_ok=True)
    (d / "rtl" / "suma.v").write_text(SUMA)
    r = {}
    for fam in ("ice40", "ecp5", "gowin"):
        r[fam] = {}
        for n in ns:
            cfg = {"top": "suma", "reloj": "clk", "verilog": ["rtl/suma.v"], "parametros": {"N": n},
                   "frecuencia_mhz": 100}
            s = B.sintetizar(d, cfg, fam)
            r[fam][n] = {"fmax_mhz": s.get("fmax_mhz"), "recursos": s["recursos"]}
            print(fam, n, r[fam][n], flush=True)
    return r


# ---------------------------------------------------------------- multiplicadores
def mult(ws=(8, 12, 16, 18, 20, 24, 27, 32, 36, 40, 48)):
    r = {"ice40": {}, "ecp5": {}, "gowin": {}, "xilinx": {}, "ecp5_sin_dsp": {}}
    ordenes = {"ice40": "synth_ice40 -dsp", "ecp5": "synth_ecp5", "gowin": "synth_gowin",
               "xilinx": "synth_xilinx -family xcup", "ecp5_sin_dsp": "synth_ecp5 -nodsp"}
    for w in ws:
        v = (f"module m{w}(input clk, input signed [{w - 1}:0] a, b, output reg signed [{2 * w - 1}:0] p);\n"
             f"  always @(posedge clk) p <= a * b;\nendmodule\n")
        for fam, orden in ordenes.items():
            if fam == "ecp5_sin_dsp" and w > 32:
                continue
            c = yosys(v, orden, f"m{w}")
            r[fam][w] = {"dsp":
                         cuenta(c, dict(B.CLASES)["dsp"]),
                         "lut": cuenta(c, dict(B.CLASES)["lut"])}
        print(w, {f: r[f].get(w) for f in r}, flush=True)
    return r


# ---------------------------------------------------------------- memorias
def mem(ws=range(1, 37), aw=10):
    r = {"ice40": {}, "ecp5": {}, "gowin": {}, "xilinx": {}}
    ordenes = {"ice40": "synth_ice40", "ecp5": "synth_ecp5", "gowin": "synth_gowin",
               "xilinx": "synth_xilinx -family xcup"}
    for w in ws:
        v = (f"module r{w}(input clk, we, input [{aw - 1}:0] wa, ra, input [{w - 1}:0] d,"
             f" output reg [{w - 1}:0] q);\n  reg [{w - 1}:0] m [0:{(1 << aw) - 1}];\n"
             f"  always @(posedge clk) begin if (we) m[wa] <= d; q <= m[ra]; end\nendmodule\n")
        for fam, orden in ordenes.items():
            c = yosys(v, orden, f"r{w}")
            bram = {k: n for k, n in c.items() if re.search(dict(B.CLASES)["bram"], k)}
            r[fam][w] = {"bram": sum(bram.values()), "celdas": bram, "lut": cuenta(c, dict(B.CLASES)["lut"])}
        print(w, {f: r[f][w]["bram"] for f in r}, flush=True)
    return r


# ---------------------------------------------------------------- memoria distribuida
# LUT6 físicas que ocupa cada primitiva de RAM distribuida de AMD (UG574)
LUT_POR_RAM = {"RAM32M": 4, "RAM32M16": 8, "RAM64M": 4, "RAM64M8": 8, "RAM32X1D": 2, "RAM64X1D": 2,
               "RAM128X1D": 4, "RAM256X1D": 8, "RAM32X1S": 1, "RAM64X1S": 1, "RAM128X1S": 2, "RAM256X1S": 4,
               "RAM512X1S": 8}


def dist(ds=(16, 32, 64, 128, 256, 512, 1024), w=16):
    r = {}
    for d in ds:
        aw = (d - 1).bit_length()
        v = (f"module d{d}(input clk, we, input [{aw - 1}:0] wa, ra, input [{w - 1}:0] dd,"
             f" output reg [{w - 1}:0] q);\n  reg [{w - 1}:0] m [0:{d - 1}];\n"
             f"  always @(posedge clk) begin if (we) m[wa] <= dd; q <= m[ra]; end\nendmodule\n")
        c = yosys(v, "synth_xilinx -family xcup -nobram", f"d{d}")
        ram = sum(LUT_POR_RAM.get(k, 0) * n for k, n in c.items())
        r[d] = {"lut_ram": ram, "lut_logica": cuenta(c, r"^LUT\d"), "muxf": cuenta(c, r"MUXF"), "celdas": c}
        print(d, r[d], flush=True)
    return r


if __name__ == "__main__":
    pedidas = sys.argv[1:] or ["luts", "suma", "mult", "mem"]
    datos = json.loads(SALIDA.read_text()) if SALIDA.exists() else {}
    for p in pedidas:
        datos[p] = globals()[p]()
        SALIDA.write_text(json.dumps(datos, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print("escrito", SALIDA)
