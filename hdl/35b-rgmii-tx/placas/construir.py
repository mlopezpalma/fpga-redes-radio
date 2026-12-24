"""Bitstream de 35b-rgmii-tx para la Colorlight i5 con la cadena abierta (capítulo 35).

    ~/.venvs/fpga/bin/python hdl/35b-rgmii-tx/placas/construir.py

yosys (synth_ecp5) → nextpnr-ecp5 (--25k, CABGA381, grado 6, 125 MHz) → ecppack. Lo hace dos veces: con
REG_RAM = 1 (el diseño del libro) y con REG_RAM = 0 (la BRAM sin registro detrás, que no llega a 125 MHz).
Guarda los bitstreams en .construccion/35b-placa/, los extractos del informe en
evidencia/caminos/35b-colorlight_i5-reg*.txt y las cifras en evidencia/35b-placa.json. Usa las funciones de informe de hdl/06a-barrido/placas/construir.py.
"""
import importlib.util
import json
import re
import shutil
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
DISENO = AQUI.parent
REPO = DISENO.parents[1]
_spec = importlib.util.spec_from_file_location("c06", REPO / "hdl" / "06a-barrido" / "placas" / "construir.py")
C06 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C06)

SALIDA = REPO / ".construccion" / "35b-placa"
FUENTES = [AQUI / "top_colorlight_i5.v", AQUI / "pll125.v", DISENO / "rtl" / "udp_rgmii.v",
           DISENO / "rtl" / "rgmii_tx.v", REPO / "hdl" / "35a-udp" / "rtl" / "udp_tx.v",
           REPO / "hdl" / "34c-crc" / "rtl" / "crc.v"]


def construye(reg_ram):
    """reg_ram = 1: el diseño del libro; 0: la BRAM sin registro detrás (la primera versión, que no llega)."""
    d = SALIDA / f"reg_ram{reg_ram}"
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    r = {"placa": "colorlight_i5", "top": "top_colorlight_i5", "restricciones": "colorlight_i5.lpf",
         "reloj_mhz": 125, "reg_ram": reg_ram, "segundos": {}}
    lectura = "; ".join(f"read_verilog {f}" for f in FUENTES) + f"; chparam -set REG_RAM {reg_ram} udp_rgmii"
    _, r["segundos"]["sintesis"] = C06.ejecutar(
        ["yowasp-yosys", "-q", "-l", "sintesis.log", "-p", lectura, "-p",
         "synth_ecp5 -top top_colorlight_i5 -json red.json; tee -q -o stat.json stat -json"], d)
    r["celdas"] = json.loads((d / "stat.json").read_text())["design"].get("num_cells_by_type", {})
    _, r["segundos"]["colocacion_rutado"] = C06.ejecutar(
        ["yowasp-nextpnr-ecp5", "--25k", "--package", "CABGA381", "--speed", "6", "--lpf",
         str(AQUI / "colorlight_i5.lpf"), "--json", "red.json", "--textcfg", "placa.config", "--freq", "125",
         "--seed", "1", "--timing-allow-fail", "--report", "informe.json", "--log", "pnr.log"], d)
    log = (d / "pnr.log").read_text()
    fm = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", log)
    r["fmax_mhz"] = float(fm[-1])
    r["cumple"] = r["fmax_mhz"] >= 125
    pasos = re.findall(r"Info:\s+(clk-to-q|routing|logic|setup)\s+([\d.]+)", "\n".join(C06.seccion_reloj(log)))
    r["camino"] = [(t, float(x)) for t, x in pasos]
    inf = json.loads((d / "informe.json").read_text())
    r["uso"] = {k: v for k, v in inf.get("utilization", {}).items() if v.get("used")}
    _, r["segundos"]["empaquetado"] = C06.ejecutar(
        ["yowasp-ecppack", "--compress", "--input", "placa.config", "--bit", "placa.bit"], d)
    r["bitstream_bytes"] = (d / "placa.bit").stat().st_size
    (REPO / "evidencia" / "caminos").mkdir(parents=True, exist_ok=True)
    (REPO / "evidencia" / "caminos" / f"35b-colorlight_i5-reg{reg_ram}.txt").write_text(
        f"# nextpnr 0.11 (YoWASP), 35b-rgmii-tx en la Colorlight i5, REG_RAM = {reg_ram}, --freq 125 --seed 1\n"
        + "\n".join(C06.extracto(log)) + "\n", encoding="utf-8")
    return r


def main():
    ev = {"fecha": time.time(), "con_registro": construye(1), "sin_registro": construye(0)}
    (REPO / "evidencia" / "35b-placa.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n",
                                                        encoding="utf-8")
    for k in ("con_registro", "sin_registro"):
        print(k, ev[k]["fmax_mhz"], ev[k]["cumple"], ev[k]["camino"][:2])


if __name__ == "__main__":
    main()
