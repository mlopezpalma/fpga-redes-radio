"""Barrido del CRC-32 paralelo de hdl/34c-crc con yosys: LUT frente a D (bits por ciclo), en LUT de 4 entradas
(ECP5) y de 6 (AMD UltraScale+). Escribe evidencia/34c-barrido.json, que lee calculos/cap34.py.

Necesita yosys (YoWASP): ~/.venvs/fpga/bin/python calculos/cap34_barrido.py
"""
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
BIN = Path(sys.executable).parent
FUENTE = REPO / "hdl" / "34c-crc" / "rtl" / "crc.v"
SINTESIS = {"ecp5": "synth_ecp5", "xilinx": "synth_xilinx -family xcup"}


def sintetiza(familia, d):
    with tempfile.TemporaryDirectory() as tmp:
        orden = (f"read_verilog {FUENTE}; chparam -set D {d} crc_paralelo; "
                 f"{SINTESIS[familia]} -top crc_paralelo; tee -q -o st.json stat -json")
        subprocess.run([str(BIN / "yowasp-yosys"), "-q", "-p", orden], cwd=tmp, check=True, timeout=1800,
                       env=dict(os.environ, PATH=f"{BIN}:{os.environ['PATH']}"), capture_output=True)
        celdas = json.loads((Path(tmp) / "st.json").read_text())["modules"]["\\crc_paralelo"]["num_cells_by_type"]
    return {"lut": sum(n for c, n in celdas.items() if re.match(r"LUT\d$", c)), "celdas": celdas}


if __name__ == "__main__":
    res = {f: {d: sintetiza(f, d) for d in (1, 2, 4, 8, 16, 32, 64)} for f in SINTESIS}
    (REPO / "evidencia" / "34c-barrido.json").write_text(
        json.dumps({"yosys": "0.72 (YoWASP)", "familias": res}, indent=1) + "\n", encoding="utf-8")
    print({f: {d: v["lut"] for d, v in r.items()} for f, r in res.items()})
