"""Vivado sintetiza también VHDL-2008: implementa la versión VHDL de 08a y de 08b en el K26 con las mismas
órdenes que herramientas/banco.py usa para la versión Verilog, y guarda recursos y holgura en
evidencia/08-vivado-vhdl.json para compararlos con la fila «kria» de la evidencia de cada diseño.
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/08a-suma-ventana-vhdl/vivado/vhdl_k26.py
"""
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

DISENOS = {"08a-suma-ventana-vhdl": "suma_ventana", "08b-producto-q": "producto_q"}


def una(nombre, top):
    diseno = REPO / "hdl" / nombre
    cfg = banco.cargar(diseno)
    dir_b = banco.CONSTRUCCION / nombre / "vivado-vhdl"
    if dir_b.exists():
        shutil.rmtree(dir_b)
    dir_b.mkdir(parents=True)
    mhz = cfg.get("vivado_mhz", 300)
    fuentes = " ".join(str(diseno / f) for f in cfg["vhdl"] if not f.startswith("tb/"))
    (dir_b / "k26.tcl").write_text(f"""read_vhdl -vhdl2008 {{{fuentes}}}
synth_design -top {top} -part {banco.PARTE_K26} -mode out_of_context
create_clock -period {1000 / mhz:.3f} -name clk [get_ports clk]
opt_design
place_design
route_design
report_utilization -file util.txt
report_timing_summary -file tiempos.txt
""")
    t0 = time.time()
    p = subprocess.run([str(banco.VIVADO[-1]), "-mode", "batch", "-nojournal", "-nolog", "-source", "k26.tcl"],
                       cwd=dir_b, capture_output=True, text=True, timeout=3600)
    if not (dir_b / "util.txt").exists():
        return {"error": [l for l in p.stdout.splitlines() if l.startswith("ERROR")][:3]}
    util = (dir_b / "util.txt").read_text()
    import re

    def uso(n):
        m = re.search(rf"^\|\s*{re.escape(n)}\s*\|\s*([\d.]+)", util, re.M)
        return float(m.group(1)) if m else 0
    tiempos = (dir_b / "tiempos.txt").read_text()
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)", tiempos, re.S)
    return {"recursos": {"lut": int(uso("CLB LUTs")), "ff": int(uso("CLB Registers")),
                         "acarreo": int(uso("CARRY8")), "bram": uso("Block RAM Tile"), "dsp": int(uso("DSPs"))},
            "objetivo_mhz": mhz, "wns_ns": float(m.group(1)) if m else None,
            "segundos": round(time.time() - t0, 1)}


def main():
    res = {n: una(n, t) for n, t in DISENOS.items()}
    res["fecha"] = time.strftime("%Y-%m-%d")
    (REPO / "evidencia" / "08-vivado-vhdl.json").write_text(json.dumps(res, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(res, indent=1))


if __name__ == "__main__":
    main()
