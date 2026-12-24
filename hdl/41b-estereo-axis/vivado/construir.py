"""Construye el diseño de bloques de 41b para la KR260 con Vivado y guarda lo medido (capítulo 41).

    ~/.venvs/fpga/bin/python hdl/41b-estereo-axis/vivado/construir.py [bd|informes]

«bd»: ejecuta kr260_bd.tcl en .construccion/41b-kr260/ (bitstream, .hwh y .xsa) y escribe evidencia/41b-kr260.json
(tiempos de cada paso, recursos totales y por bloque, WNS y WHS, direcciones) y los informes en
evidencia/caminos/41b-kr260-*.txt. «informes»: vuelve a leer los informes sin lanzar Vivado.
"""
import json
import re
import subprocess
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

SALIDA = REPO / ".construccion" / "41b-kr260"
EVID = REPO / "evidencia"


def bd(ejecutar=True):
    SALIDA.mkdir(parents=True, exist_ok=True)
    if ejecutar:
        t0 = time.time()
        p = subprocess.run([str(banco.VIVADO[-1]), "-mode", "batch", "-nojournal", "-log", "vivado.log",
                            "-source", str(AQUI / "kr260_bd.tcl"), "-tclargs", str(SALIDA)],
                           cwd=SALIDA, capture_output=True, text=True, timeout=7200)
        if p.returncode != 0 or not (SALIDA / "kr260.bit").exists():
            print(p.stdout[-3000:])
            raise SystemExit("Vivado falla")
        (SALIDA / "segundos.txt").write_text(str(round(time.time() - t0, 1)))
    log = (SALIDA / "vivado.log").read_text(errors="ignore")
    pasos = {}
    for run, ext in (("synth_1", "*.vds"), ("impl_1", "*.vdi")):
        for f in (SALIDA / "proyecto" / "kr260_estereo.runs" / run).glob(ext):
            t = f.read_text(errors="ignore")
            for paso in ("synth_design", "opt_design", "place_design", "route_design", "write_bitstream"):
                m = re.findall(rf"{paso}: Time \(s\): cpu = [\d:]+ ; elapsed = (\d+):(\d+):(\d+)", t)
                if m:
                    h, mi, s = map(int, m[-1])
                    pasos[paso] = h * 3600 + mi * 60 + s
    util = (SALIDA / "util.txt").read_text()
    jer = (SALIDA / "util_jerarquia.txt").read_text()
    tiempos = (SALIDA / "tiempos.txt").read_text()

    def uso(nombre):
        m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)\s*\|\s*[\d.]+\s*\|\s*[\d.]+\s*\|"
                      rf"\s*([\d.]+)\s*\|", util, re.M)
        return {"usado": float(m.group(1)), "disponible": float(m.group(2))} if m else None
    bloques = {}
    cab = None
    for l in jer.splitlines():
        if cab is None and l.startswith("|") and "Total LUTs" in l:
            cab = [c.strip() for c in l.strip("|").split("|")]
            continue
        m = re.match(r"\|     (\w+)\s+\|", l)   # los bloques del diseño, a cuatro espacios de sangría
        if cab and m:
            celdas = [c.strip() for c in l.strip().strip("|").split("|")]
            fila = dict(zip(cab, celdas))
            bloques[m.group(1)] = {"modulo": fila.get("Module"), "lut": int(fila["Total LUTs"]),
                                   "ff": int(fila["FFs"]), "bram": float(fila.get("RAMB36", 0)) +
                                   float(fila.get("RAMB18", 0)) / 2, "dsp": int(fila.get("DSP Blocks", 0))}
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", tiempos, re.S)
    bdj = next((SALIDA / "proyecto").rglob("kr260.bd")).read_text()
    fpl = re.search(r'"PSU__CRL_APB__PL0_REF_CTRL__ACT_FREQMHZ": \{\s*"value": "([\d.]+)"', bdj)
    ev = {"fecha": time.time(), "vivado": re.search(r"Vivado v(\d+\.\d+)", log).group(1),
          "segundos_total": float((SALIDA / "segundos.txt").read_text()), "segundos": pasos,
          "pl_clk0_real_mhz": float(fpl.group(1)) if fpl else None,
          "lut": uso("CLB LUTs"), "ff": uso("CLB Registers"), "bram": uso("Block RAM Tile"),
          "dsp": uso("DSPs"), "bloques": bloques,
          "celdas": re.findall(r"^CELDA (\S+) (\S+)", log, re.M),
          "direcciones": re.findall(r"^DIRECCION (\S+) (\S+)\s+(\S+)", log, re.M),
          "wns_ns": float(m.group(1)) if m else None, "whs_ns": float(m.group(2)) if m else None,
          "bitstream_bytes": (SALIDA / "kr260.bit").stat().st_size}
    (EVID / "caminos").mkdir(parents=True, exist_ok=True)
    for nombre in ("util", "util_jerarquia", "tiempos"):
        (EVID / "caminos" / f"41b-kr260-{nombre}.txt").write_text((SALIDA / f"{nombre}.txt").read_text())
    (EVID / "41b-kr260.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps({k: v for k, v in ev.items() if k != "bloques"}, ensure_ascii=False))
    print(json.dumps(ev["bloques"], ensure_ascii=False))


if __name__ == "__main__":
    bd(ejecutar="informes" not in sys.argv[1:])
