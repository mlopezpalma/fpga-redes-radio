"""12a-carga hasta el bitstream en tres placas, con las restricciones de hdl/06a-barrido/placas (capítulo 12).

    ~/.venvs/fpga/bin/python hdl/12a-carga/placas/construir.py

Reutiliza de 06a el reset de arranque (arranque.v), los .pcf, .lpf y .cst, y las órdenes de nextpnr y de los
empaquetadores de 06a-barrido/placas/construir.py; solo cambian los envoltorios, que están aquí. Guarda en
evidencia/12a-placas.json la ocupación y la Fmax de cada placa y la firma que deben mostrar los LED, calculada con
modelo.firma_final (K = 16, 65 536 ciclos).
"""
from __future__ import annotations

import importlib.util
import json
import re
import shutil
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
DISENO = AQUI.parent
REPO = DISENO.parents[1]
P06 = REPO / "hdl" / "06a-barrido" / "placas"
sys.dont_write_bytecode = True


def _cargar(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


C06 = _cargar("construir06", P06 / "construir.py")
MODELO = _cargar("modelo12a", DISENO / "modelo.py")
SALIDA = REPO / ".construccion" / "12a-placas"
K, CICLOS = 16, 65536


def placa(nombre: str, p: dict) -> dict:
    d = SALIDA / nombre
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    fuentes = [DISENO / "rtl" / "carga.v", P06 / "arranque.v", AQUI / f"{p['top']}.v"]
    lectura = "; ".join(f"read_verilog {f}" for f in fuentes)
    C06.ejecutar(["yowasp-yosys", "-q", "-p", lectura, "-p", f"{p['synth']} -top {p['top']} -json red.json"], d)
    pnr = [x.format(r=P06 / p["restr"]) for x in p["pnr"]]
    q, seg = C06.ejecutar([*pnr, "--json", "red.json", "--freq", str(p["mhz"]), "--seed", "1", "--log", "pnr.log"], d)
    log = (d / "pnr.log").read_text()
    fm = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", log)
    uso = {n: [int(a), int(b)] for n, a, b in re.findall(r"Info:\s+(\w+):\s+(\d+)/\s*(\d+)", log) if a != "0"}
    C06.ejecutar(p["pack"], d)
    return {"restricciones": f"hdl/06a-barrido/placas/{p['restr']}", "reloj_mhz": p["mhz"], "segundos_pnr": seg,
            "fmax_mhz": float(fm[-1]) if fm else None, "uso": uso,
            "bitstream_bytes": (d / p["bit"]).stat().st_size}


def main():
    ev = {"k": K, "ciclos": CICLOS, "firma": MODELO.firma_final(K, CICLOS)}
    for nombre, p in C06.PLACAS.items():
        ev[nombre] = placa(nombre, p)
        print(nombre, json.dumps(ev[nombre]), flush=True)
    ev["fecha"] = time.time()
    (REPO / "evidencia" / "12a-placas.json").write_text(json.dumps(ev, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
