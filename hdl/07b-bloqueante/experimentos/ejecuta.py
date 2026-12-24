"""Qué hace cada herramienta con tres ficheros de prueba de SystemVerilog.

cerrojo_v.v y cerrojo_sv.sv: lógica combinacional incompleta (always @* frente a always_comb).
interfaz.sv: una interfaz con modport.
Pasa cada uno por Icarus (iverilog -g2012), yosys (read_verilog -sv; synth) y Vivado
(synth_design para el K26) y escribe evidencia/07b-experimentos.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/07b-bloqueante/experimentos/ejecuta.py
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

TRABAJO = REPO / ".construccion" / "07b-experimentos"
CASOS = {"cerrojo_v.v": "cerrojo_v", "cerrojo_sv.sv": "cerrojo_sv", "interfaz.sv": "con_interfaz"}


def ejecuta(orden, cwd):
    p = subprocess.run(orden, cwd=cwd, capture_output=True, text=True, timeout=1800)
    return p.returncode, p.stdout + p.stderr


def icarus(f):
    rc, txt = ejecuta(["iverilog", "-g2012", "-o", "/dev/null", str(AQUI / f)], TRABAJO)
    return {"acepta": rc == 0, "mensajes": [l for l in txt.splitlines() if l.strip()][:3]}


def yosys(f, top):
    rc, txt = ejecuta([str(banco.BIN / "yowasp-yosys"), "-p", f"read_verilog -sv {AQUI / f}",
                       "-p", f"synth -top {top}; stat"], TRABAJO)
    celdas = dict((t, int(n)) for n, t in re.findall(r"^\s+(\d+)\s+(\$_\w+_)\s*$", txt, re.M))
    avisos = [l for l in txt.splitlines() if l.startswith(("Warning", "ERROR")) or "Warning:" in l]
    return {"acepta": rc == 0, "cerrojos": sum(n for t, n in celdas.items() if "DLATCH" in t),
            "biestables": sum(n for t, n in celdas.items() if "DFF" in t),
            "avisos": len(avisos), "mensajes": avisos[:2]}


def vivado(f, top):
    if not banco.VIVADO:
        return {}
    d = TRABAJO / f"vivado-{top}"
    d.mkdir(parents=True, exist_ok=True)
    (d / "s.tcl").write_text(f"read_verilog -sv {AQUI / f}\n"
                             f"synth_design -top {top} -part {banco.PARTE_K26} -mode out_of_context\n"
                             "report_utilization -file util.txt\n")
    rc, txt = ejecuta([str(banco.VIVADO[-1]), "-mode", "batch", "-nojournal", "-nolog",
                       "-source", "s.tcl"], d)
    util = (d / "util.txt").read_text() if (d / "util.txt").exists() else ""
    m = re.search(r"^\|\s*Register as Latch\s*\|\s*(\d+)", util, re.M)
    m2 = re.search(r"^\|\s*Register as Flip Flop\s*\|\s*(\d+)", util, re.M)
    avisos = [l for l in txt.splitlines() if re.match(r"(WARNING|CRITICAL WARNING|ERROR): \[Synth", l)]
    return {"acepta": rc == 0 and bool(util), "cerrojos": int(m.group(1)) if m else None,
            "biestables": int(m2.group(1)) if m2 else None,
            "mensajes": [a[:160] for a in avisos if "atch" in a or "ERROR" in a][:2]}


def main():
    if TRABAJO.exists():
        shutil.rmtree(TRABAJO)
    TRABAJO.mkdir(parents=True)
    res = {f: {"icarus": icarus(f), "yosys": yosys(f, top), "vivado": vivado(f, top)}
           for f, top in CASOS.items()}
    destino = REPO / "evidencia" / "07b-experimentos.json"
    destino.write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(res, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
