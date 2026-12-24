"""Potencia estimada por Vivado de cada pieza de las aplicaciones del capítulo 59 → evidencia/59-potencia.json.

Para cada diseño: síntesis e implementación fuera de contexto en el K26 (la parte de la Kria), reloj de
100 MHz y report_power con la actividad por defecto de Vivado (sin vectores: 12,5 % de conmutación en las
entradas). Es una estimación de la herramienta, no una medida: la medida en placa queda en MEDIDAS.md.
Los diseños se lanzan uno detrás de otro (una sola síntesis a la vez).
Uso (desde repo/): ~/.venvs/fpga/bin/python calculos/cap59_potencia.py [diseño ...]
"""
import json
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parents[1]
SALIDA = REPO / "evidencia" / "59-potencia.json"
VIVADO = sorted(Path("/tools").glob("Xilinx*/Vivado/*/bin/vivado"))
PARTE = "xck26-sfvc784-2LV-c"
DISENOS = ["hdl/59a-espectrograma", "hdl/59b-palabras", "hdl/59c-modulaciones", "hdl/59d-anomalias",
           "hdl/30b-pdm", "hdl/29b-polifasico", "hdl/33b-mediana", "hdl/33d-centroide", "hdl/55a-conv2d",
           "hdl/51a-neurona"]
MHZ = 100


def potencia(diseno):
    d = REPO / diseno
    cfg = yaml.safe_load((d / "fpga.yaml").read_text(encoding="utf-8"))
    dir_b = REPO / ".construccion" / d.name / "potencia"
    if dir_b.exists():
        shutil.rmtree(dir_b)
    dir_b.mkdir(parents=True)
    for f in list(d.glob("rtl/*.hex")) + list(d.glob("rtl/*.vh")) + list(d.glob("rtl/*.mem")):
        shutil.copy(f.resolve(), dir_b / f.name)
    gen = " ".join(f"-generic {k}={v}" for k, v in (cfg.get("parametros") or {}).items())
    lect = "\n".join(f"read_verilog -sv {(d / f).resolve()}" for f in cfg["verilog"])
    (dir_b / "p.tcl").write_text(f"""{lect}
synth_design -top {cfg['top']} -part {PARTE} -mode out_of_context {gen}
create_clock -period {1000 / MHZ:.3f} -name clk [get_ports {cfg.get('reloj', 'clk')}]
opt_design
place_design
route_design
report_power -file potencia.txt
report_utilization -file util.txt
""")
    t0 = time.time()
    p = subprocess.run([str(VIVADO[-1]), "-mode", "batch", "-nojournal", "-nolog", "-source", "p.tcl"],
                       cwd=dir_b, capture_output=True, text=True, timeout=3600)
    txt = (dir_b / "potencia.txt").read_text() if (dir_b / "potencia.txt").exists() else ""

    def campo(nombre):
        m = re.search(rf"\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)", txt)
        return float(m.group(1)) if m else None
    res = {"total_w": campo("Total On-Chip Power (W)"), "dinamica_w": campo("Dynamic (W)"),
           "estatica_w": campo("Device Static (W)"), "mhz": MHZ, "segundos": round(time.time() - t0, 1),
           "vivado": (re.search(r"Vivado v(\d+\.\d+)", p.stdout) or [None, None])[1]}
    for nombre in ("Clocks", "CLB Logic", "Signals", "Block RAM", "DSPs"):
        res[nombre] = campo(nombre)
    if res["total_w"] is None:
        res["error"] = [l for l in p.stdout.splitlines() if l.startswith("ERROR")][:3]
    return res


if __name__ == "__main__":
    previo = json.loads(SALIDA.read_text()) if SALIDA.exists() else {}
    for dis in sys.argv[1:] or DISENOS:
        previo[Path(dis).name] = potencia(dis)
        print(dis, previo[Path(dis).name], flush=True)
        SALIDA.write_text(json.dumps(previo, indent=1) + "\n")
