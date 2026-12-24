"""Flujo completo de 06a-barrido en cada placa, hasta el bitstream (capítulo 6).

    ~/.venvs/fpga/bin/python hdl/06a-barrido/placas/construir.py placas [icebreaker ...]
    ~/.venvs/fpga/bin/python hdl/06a-barrido/placas/construir.py anchos

«placas»: yosys → nextpnr → empaquetador (icepack, ecppack, gowin_pack) con las restricciones de cada placa, y
Vivado hasta write_bitstream para la KV260. Guarda los bitstreams en .construccion/06a-placas/, los extractos de
los informes en evidencia/caminos/06a-*.txt y las cifras (tiempos de cada paso, recursos, Fmax, tamaño del
bitstream) en evidencia/06a-placas.json.
«anchos»: sintetiza hdl/06b-contador con W de 4 a 64 en iCE40, ECP5, Gowin y el K26 con las funciones del banco
(el mismo envoltorio y las mismas opciones) y guarda la Fmax de cada uno en evidencia/06b-anchos.json.
"""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
DISENO = AQUI.parent
REPO = DISENO.parents[1]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

BIN = Path(sys.executable).parent
SALIDA = REPO / ".construccion" / "06a-placas"
EVID = REPO / "evidencia"
CAMINOS = EVID / "caminos"

PLACAS = {
    "icebreaker": {"top": "top_icebreaker", "restr": "icebreaker.pcf", "mhz": 12,
                   "pnr": ["yowasp-nextpnr-ice40", "--up5k", "--package", "sg48", "--pcf", "{r}", "--asc", "placa.asc"],
                   "synth": "synth_ice40", "pack": ["yowasp-icepack", "placa.asc", "placa.bin"], "bit": "placa.bin"},
    "colorlight_i5": {"top": "top_colorlight_i5", "restr": "colorlight_i5.lpf", "mhz": 25,
                      "pnr": ["yowasp-nextpnr-ecp5", "--25k", "--package", "CABGA381", "--speed", "6", "--lpf", "{r}",
                              "--textcfg", "placa.config", "--write", "rutado.json"],
                      "synth": "synth_ecp5", "pack": ["yowasp-ecppack", "--input", "placa.config", "--bit", "placa.bit"],
                      "bit": "placa.bit"},
    "tang_nano_20k": {"top": "top_tang_nano_20k", "restr": "tang_nano_20k.cst", "mhz": 27,
                      "pnr": ["yowasp-nextpnr-himbaechel-gowin", "--device", "GW2AR-LV18QN88C8/I7",
                              "--vopt", "family=GW2A-18C", "--vopt", "cst={r}", "--write", "rutado.json"],
                      "synth": "synth_gowin", "pack": ["gowin_pack", "-d", "GW2A-18C", "-o", "placa.fs", "rutado.json"],
                      "bit": "placa.fs"},
}


def ejecutar(orden, cwd, tiempo=1800):
    import os
    entorno = dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}")
    t0 = time.time()
    p = subprocess.run(orden, cwd=cwd, capture_output=True, text=True, timeout=tiempo, env=entorno)
    if p.returncode != 0:
        raise RuntimeError(f"{orden[0]} falla:\n" + (p.stderr or p.stdout)[-2000:])
    return p, round(time.time() - t0, 1)


def bits_bitstream(ruta: Path) -> int:
    """Bits de configuración: el .fs de Gowin es texto con un carácter «0» o «1» por bit."""
    if ruta.suffix == ".fs":
        return sum(ln.count("0") + ln.count("1") for ln in ruta.read_text().splitlines() if not ln.startswith("//"))
    return ruta.stat().st_size * 8


def seccion_reloj(log: str) -> list[str]:
    """Líneas del camino crítico de reloj a reloj (no los caminos hacia las patillas, que van a «<async>»)."""
    lin = log.splitlines()
    ini = [i for i, l in enumerate(lin) if "Critical path report for clock" in l]
    if not ini:
        return []
    out = []
    for l in lin[ini[-1] + 1:]:
        if "Critical path report" in l or l.startswith("Info: Max frequency"):
            break
        out.append(l)
    return out


def extracto(log: str) -> list[str]:
    """Del log de nextpnr: la tabla de uso, el camino crítico de reloj a reloj (con los nombres de celda
    recortados a 34 caracteres para que quepa en 84 columnas) y la Fmax."""
    lin = log.splitlines()
    util = [i for i, l in enumerate(lin) if "Device utilisation" in l]
    out = []
    if util:
        out.append("Device utilisation:")
        for l in lin[util[-1] + 1:]:
            m = re.match(r"Info:\s+(\S+):\s+(\d+)/\s*(\d+)\s+(\d+)%", l)
            if not m:
                break
            if m.group(2) != "0" and m.group(1) not in ("VCC", "GND", "GSR"):
                out.append(f"  {m.group(1):>13}: {m.group(2):>5}/{m.group(3):>6} {m.group(4):>4}%")
    out += ["", "Critical path (clock to clock):", "  type      curr  total  name"]
    for l in seccion_reloj(log):
        m = re.match(r"Info:\s+(clk-to-q|routing|logic|setup)\s+([\d.]+)\s+([\d.]+)\s+(?:Source|Net)\s+(\S+)", l)
        if m:
            nombre = m.group(4) if len(m.group(4)) <= 34 else m.group(4)[:33] + "~"
            out.append(f"  {m.group(1):<8} {m.group(2):>5} {m.group(3):>6}  {nombre}")
    fmax = [l for l in lin if "Max frequency for clock" in l]
    if fmax:
        m = re.search(r"'([^']*)':\s+([\d.]+ MHz.*)", fmax[-1])
        out += ["", f"Max frequency: {m.group(2)}"]
    return out


def placa_abierta(nombre: str, p: dict) -> dict:
    d = SALIDA / nombre
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    restr = AQUI / p["restr"]
    fuentes = [DISENO / "rtl" / "barrido.v", AQUI / "arranque.v", AQUI / f"{p['top']}.v"]
    lectura = "; ".join(f"read_verilog {f}" for f in fuentes)
    r = {"placa": nombre, "top": p["top"], "restricciones": p["restr"], "reloj_mhz": p["mhz"], "segundos": {}}
    q, r["segundos"]["sintesis"] = ejecutar(["yowasp-yosys", "-q", "-l", "sintesis.log", "-p", lectura, "-p",
                                             f"{p['synth']} -top {p['top']} -json red.json; tee -q -o stat.json stat -json"], d)
    r["celdas"] = json.loads((d / "stat.json").read_text())["design"].get("num_cells_by_type", {})
    pnr = [x.format(r=restr) for x in p["pnr"]]
    q, r["segundos"]["colocacion_rutado"] = ejecutar([*pnr, "--json", "red.json", "--freq", str(p["mhz"]), "--seed", "1",
                                                      "--report", "informe.json", "--log", "pnr.log"], d)
    log = (d / "pnr.log").read_text()
    fm = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", log)
    r["fmax_mhz"] = float(fm[-1]) if fm else None
    inf = json.loads((d / "informe.json").read_text())
    r["uso"] = {k: v for k, v in inf.get("utilization", {}).items() if v.get("used")}
    pasos = re.findall(r"Info:\s+(clk-to-q|routing|logic|setup)\s+([\d.]+)", "\n".join(seccion_reloj(log)))
    r["camino"] = [(t, float(x)) for t, x in pasos]
    q, r["segundos"]["empaquetado"] = ejecutar(p["pack"], d)
    r["bitstream"] = p["bit"]
    r["bitstream_bytes"] = (d / p["bit"]).stat().st_size
    r["bits_configuracion"] = bits_bitstream(d / p["bit"])
    CAMINOS.mkdir(parents=True, exist_ok=True)
    (CAMINOS / f"06a-{nombre}.txt").write_text(
        f"# nextpnr 0.11 (YoWASP), 06a-barrido en {nombre} con {p['restr']}, --freq {p['mhz']} --seed 1\n"
        + "\n".join(extracto(log)) + "\n", encoding="utf-8")
    if (d / "rutado.json").exists() and nombre == "colorlight_i5":
        shutil.copy(d / "rutado.json", SALIDA / "colorlight_i5-rutado.json")
    return r


def extracto_vivado(tiempos: str) -> str:
    """El peor camino de report_timing_summary, hasta el detalle de los relojes, en 84 columnas."""
    lin = tiempos.splitlines()
    i = next(k for k, l in enumerate(lin) if l.startswith("Slack (MET)") or l.startswith("Slack (VIOLATED)"))
    out = []
    for l in lin[i:]:
        if l.strip().startswith("Location"):
            break
        if l.strip():
            out.append(l if len(l) <= 84 else l[:83] + "~")
    return "\n".join(out) + "\n"


def placa_vivado() -> dict:
    if not banco.VIVADO:
        return {"error": "sin Vivado"}
    d = SALIDA / "kv260"
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    (d / "kv260.tcl").write_text(f"""read_verilog {DISENO / 'rtl' / 'barrido.v'}
read_verilog {AQUI / 'arranque.v'}
read_verilog {AQUI / 'top_kv260.v'}
read_xdc {AQUI / 'kv260.xdc'}
synth_design -top top_kv260 -part {banco.PARTE_K26}
opt_design
place_design
route_design
report_utilization -file util.txt
report_timing_summary -file tiempos.txt
write_bitstream -force placa.bit
""")
    t0 = time.time()
    p = subprocess.run([str(banco.VIVADO[-1]), "-mode", "batch", "-nojournal", "-log", "vivado.log", "-source", "kv260.tcl"],
                       cwd=d, capture_output=True, text=True, timeout=3600)
    seg = round(time.time() - t0, 1)
    if p.returncode != 0 or not (d / "placa.bit").exists():
        return {"error": [l for l in p.stdout.splitlines() if l.startswith(("ERROR", "CRITICAL"))][:5] or ["vivado falla"]}
    log = (d / "vivado.log").read_text()
    pasos = {}
    for paso in ("synth_design", "opt_design", "place_design", "route_design", "write_bitstream"):
        m = re.search(rf"{paso} completed successfully.*?\n.*?Time \(s\): cpu = [\d:]+ ; elapsed = (\d+):(\d+):(\d+)", log, re.S)
        if m:
            h, mi, s = map(int, m.groups())
            pasos[paso] = h * 3600 + mi * 60 + s
    util = (d / "util.txt").read_text()
    tiempos = (d / "tiempos.txt").read_text()
    (CAMINOS / "06a-kv260-util.txt").write_text(util, encoding="utf-8")
    (CAMINOS / "06a-kv260-tiempos.txt").write_text(tiempos, encoding="utf-8")
    (CAMINOS / "06a-kv260-camino.txt").write_text(extracto_vivado(tiempos), encoding="utf-8")
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", tiempos, re.S)
    return {"placa": "kv260", "top": "top_kv260", "restricciones": "kv260.xdc", "segundos_total": seg,
            "segundos": pasos, "wns_ns": float(m.group(1)) if m else None, "whs_ns": float(m.group(2)) if m else None,
            "bitstream": "placa.bit", "bitstream_bytes": (d / "placa.bit").stat().st_size,
            "bits_configuracion": (d / "placa.bit").stat().st_size * 8,
            "vivado": re.search(r"Vivado v(\d+\.\d+)", log).group(1)}


def placas(nombres):
    arch = EVID / "06a-placas.json"
    ev = json.loads(arch.read_text()) if arch.exists() else {}
    for n in nombres:
        ev[n] = placa_vivado() if n == "kv260" else placa_abierta(n, PLACAS[n])
        print(n, json.dumps({k: v for k, v in ev[n].items() if k not in ("celdas", "camino")}, ensure_ascii=False))
    ev["fecha"] = time.time()
    arch.write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


def anchos():
    diseno = REPO / "hdl" / "06b-contador"
    res = {}
    for w in (4, 8, 16, 24, 32, 48, 64):
        cfg = banco.cargar(diseno)
        cfg["parametros"] = {"W": w}
        fila = {}
        for fam in ("ice40", "ecp5", "gowin"):
            s = banco.sintetizar(diseno, cfg, fam)
            fila[fam] = {"fmax_mhz": s.get("fmax_mhz"), "recursos": s.get("recursos")}
        k = banco.vivado(diseno, dict(cfg, vivado_mhz=500))
        fila["kria"] = {"fmax_mhz": k.get("fmax_mhz"), "wns_ns": k.get("wns_ns"), "recursos": k.get("recursos")}
        res[str(w)] = fila
        print(w, json.dumps({f: v["fmax_mhz"] for f, v in fila.items()}))
    (EVID / "06b-anchos.json").write_text(json.dumps({"fecha": time.time(), "anchos": res}, indent=1) + "\n",
                                           encoding="utf-8")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "anchos":
        anchos()
    elif a and a[0] == "placas":
        placas(a[1:] or [*PLACAS, "kv260"])
    else:
        print(__doc__)
