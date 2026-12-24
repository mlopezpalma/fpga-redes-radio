"""Medidas de síntesis del capítulo 56 con yosys: se ejecuta con ~/.venvs/fpga (YoWASP).

Escribe evidencia/56-medidas.json, que lee calculos/cap56.py:
  - popcount: LUT y celdas de acarreo de popcount(XNOR(a, b)) de n bits, combinacional, en
    iCE40 (LUT4), ECP5 (LUT4) y AMD (LUT6), escrito como árbol (hdl/56a-bnn/rtl/popcount.v)
    y como bucle (c = c + bit, que yosys recibe como una cadena de sumas);
  - mac8: el mismo producto escalar de n términos con x y w con signo de 8 bits, sin DSP.
Uso (desde repo/):  ~/.venvs/fpga/bin/python calculos/cap56_medidas.py
"""
import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "herramientas"))
import banco as B  # noqa: E402

SALIDA = REPO / "evidencia" / "56-medidas.json"
TMP = B.CONSTRUCCION / "56-medidas"
POP = (REPO / "hdl" / "56a-bnn" / "rtl" / "popcount.v").read_text()
FAMILIAS = {"ice40": "synth_ice40", "ecp5": "synth_ecp5 -nodsp", "xilinx": "synth_xilinx -family xcup -nodsp"}
NS = [4, 8, 16, 32, 64, 128, 256, 512]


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


def recursos(celdas):
    r = B.clasificar(celdas)
    return {"lut": r["lut"], "acarreo": r["acarreo"],
            "celdas": sum(v for k, v in celdas.items() if not re.search(r"BUF|GND|VCC", k))}


def arbol(n):
    w = n.bit_length()
    return (POP + f"module pc_arbol(input [{n - 1}:0] a, b, output [{w - 1}:0] c);\n"
            f"  popcount #(.N({n}), .W({w})) u (.x(~(a ^ b)), .c(c));\nendmodule\n")


def bucle(n):
    w = n.bit_length()
    return (f"module pc_bucle(input [{n - 1}:0] a, b, output reg [{w - 1}:0] c);\n"
            f"  integer i;\n  always @* begin\n    c = 0;\n"
            f"    for (i = 0; i < {n}; i = i + 1) c = c + (a[i] ~^ b[i]);\n  end\nendmodule\n")


def mac8(n):
    w = 16 + n.bit_length()
    return (f"module mac8(input signed [{8 * n - 1}:0] x, w, output reg signed [{w - 1}:0] y);\n"
            f"  integer i;\n  always @* begin\n    y = 0;\n"
            f"    for (i = 0; i < {n}; i = i + 1)\n"
            f"      y = y + $signed(x[8*i +: 8]) * $signed(w[8*i +: 8]);\n  end\nendmodule\n")


def main():
    r = {"ns": NS, "popcount_arbol": {}, "popcount_bucle": {}, "mac8": {}}
    for fam, orden in FAMILIAS.items():
        for clave, gen, top, ns in (("popcount_arbol", arbol, "pc_arbol", NS),
                                    ("popcount_bucle", bucle, "pc_bucle", NS),
                                    ("mac8", mac8, "mac8", [4, 8, 16])):
            r[clave][fam] = {}
            for n in ns:
                r[clave][fam][n] = recursos(yosys(gen(n), orden, top))
                print(clave, fam, n, r[clave][fam][n], flush=True)
    SALIDA.write_text(json.dumps(r, indent=1) + "\n")


if __name__ == "__main__":
    main()
