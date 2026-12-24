"""Recursos y frecuencia de 60b en una ECP5 85K (LFE5U-85F), y de cada bloque en la ECP5, con yosys y nextpnr.

El banco coloca en la ECP5 25K, donde 60b no cabe (necesita más multiplicadores de los que tiene). Este guion repite
lo mismo que banco.py (síntesis, el mismo envoltorio de tres patillas, nextpnr con semilla 1) con --25k, que
se detiene y deja la cuenta de recursos, y con --85k, y
sintetiza por separado cada bloque con los parámetros con que lo usa 60b. Escribe evidencia/60b-ecp5-85k.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/60b-radio-cognitiva/ecp5_85k.py   (unos minutos)
"""
import json
import re
import shutil
import sys
import time
from pathlib import Path

import yaml

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[1]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

DIR = banco.CONSTRUCCION / AQUI.name / "ecp5-85k"
# bloque: (módulo, parámetros con que lo instancia 60b)
BLOQUES = {"espectrometro": ("espectrometro", {"N": 128, "W": 16, "L": 3}), "cfar": ("cfar", {}),
           "ddc": ("ddc", {}), "rasgos": ("rasgos", {}), "red": ("mlp", {"N0": 8, "N1": 16, "N2": 5, "P": 8})}


def recursos(cfg, top, pars):
    lectura = "; ".join(f"read_verilog -sv {AQUI / f}" for f in cfg["verilog"])
    if pars:
        lectura += f"; chparam {' '.join(f'-set {k} {v}' for k, v in pars.items())} {top}"
    st = DIR / f"stat-{top}.json"
    banco._ejecutar(["yowasp-yosys", "-q", "-p", lectura, "-p", f"synth_ecp5 -top {top}; tee -q -o {st} stat -json"], DIR)
    celdas = json.loads(st.read_text())["design"].get("num_cells_by_type", {})
    return banco.clasificar(celdas)


def utilizacion(texto):
    """Las líneas «Info:   CELDA:  usadas/ hay  porcentaje%» del informe de nextpnr."""
    uso = {}
    for linea in texto.splitlines():
        m = re.match(r"Info:\s+(\w+):\s+(\d+)/\s*(\d+)\s+(\d+)%", linea.strip())
        if m:
            uso[m.group(1)] = [int(m.group(2)), int(m.group(3))]
    return uso


def main():
    cfg = yaml.safe_load((AQUI / "fpga.yaml").read_text(encoding="utf-8"))
    cfg["parametros"] = {}
    if DIR.exists():
        shutil.rmtree(DIR)
    DIR.mkdir(parents=True)
    banco._copiar_datos(AQUI, DIR)
    t0 = time.time()
    res = {"parte": "LFE5U-85F CABGA381", "bloques": {}}
    for nombre, (top, pars) in BLOQUES.items():
        res["bloques"][nombre] = recursos(cfg, top, pars)
    res["total"] = recursos(cfg, cfg["top"], {})
    env = DIR / "envoltorio.v"
    env.write_text(banco.envoltorio(cfg, banco._puertos(AQUI, cfg, DIR)))
    lectura = "; ".join(f"read_verilog -sv {AQUI / f}" for f in cfg["verilog"])
    red = DIR / "red.json"
    banco._ejecutar(["yowasp-yosys", "-q", "-p", lectura + f"; read_verilog {env}",
                     "-p", f"synth_ecp5 -top banco_envoltorio -json {red}"], DIR)
    # primero la 25K del banco: nextpnr cuenta los recursos y se detiene si no caben
    p = banco._ejecutar(["yowasp-nextpnr-ecp5", "--25k", "--package", "CABGA381", "--json", str(red),
                         "--freq", str(cfg.get("frecuencia_mhz", 50)), "--seed", "1"], DIR, tiempo=3600)
    res["ecp5_25k"] = {"utilizacion": utilizacion(p.stderr), "pnr_ok": p.returncode == 0,
                       "error": [l for l in p.stderr.splitlines() if "ERROR" in l][:2]}
    p = banco._ejecutar(["yowasp-nextpnr-ecp5", "--85k", "--package", "CABGA381", "--json", str(red),
                         "--freq", str(cfg.get("frecuencia_mhz", 50)), "--seed", "1", "--textcfg", "salida.config"],
                        DIR, tiempo=3600)
    fmax = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", p.stderr)
    res["fmax_mhz"] = float(fmax[-1]) if fmax else None
    res["utilizacion"] = utilizacion(p.stderr)
    res["pnr_ok"] = p.returncode == 0
    res["segundos"] = round(time.time() - t0, 1)
    (REPO / "evidencia" / "60b-ecp5-85k.json").write_text(json.dumps(res, ensure_ascii=False, indent=1) + "\n")
    print(json.dumps(res, ensure_ascii=False))


if __name__ == "__main__":
    main()
