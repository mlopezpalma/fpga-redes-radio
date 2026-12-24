"""Construye el diseño de bloques de 13a para la KV260 con Vivado y guarda lo medido (capítulo 13).

    ~/.venvs/fpga/bin/python hdl/13a-axi-lite/vivado/construir.py [bd] [partes]

«bd»: ejecuta kv260_bd.tcl en .construccion/13a-kv260/ (bitstream, .hwh y .xsa) y escribe
evidencia/13a-kv260.json (tiempos de cada paso, recursos por bloque, WNS y WHS) y los informes en
evidencia/caminos/13a-kv260-*.txt.
«informes»: vuelve a leer los informes de la última ejecución de «bd» sin lanzar Vivado.
«partes»: pide a Vivado los recursos de varias partes de AMD (partes.tcl) y los guarda en
evidencia/13-partes.json.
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

SALIDA = REPO / ".construccion" / "13a-kv260"
EVID = REPO / "evidencia"


def vivado(tcl, *args, cwd):
    t0 = time.time()
    p = subprocess.run([str(banco.VIVADO[-1]), "-mode", "batch", "-nojournal", "-log", "vivado.log",
                        "-source", str(tcl), "-tclargs", *args], cwd=cwd, capture_output=True, text=True,
                       timeout=7200)
    return p, round(time.time() - t0, 1)


def bd(ejecutar=True):
    """Con ejecutar=False solo vuelve a leer los informes de la última ejecución."""
    SALIDA.mkdir(parents=True, exist_ok=True)
    if ejecutar:
        p, seg = vivado(AQUI / "kv260_bd.tcl", str(SALIDA), cwd=SALIDA)
        if p.returncode != 0 or not (SALIDA / "kv260.bit").exists():
            print(p.stdout[-3000:])
            raise SystemExit("Vivado falla")
        (SALIDA / "segundos.txt").write_text(str(seg))
    seg = float((SALIDA / "segundos.txt").read_text())
    log = (SALIDA / "vivado.log").read_text(errors="ignore")
    # tiempos de cada paso, del registro de las ejecuciones
    pasos = {}
    for run in ("synth_1", "impl_1"):
        for f in (SALIDA / "proyecto" / "kv260_axi.runs" / run).glob("*.vds" if run == "synth_1" else "*.vdi"):
            texto = f.read_text(errors="ignore")
            for paso in ("synth_design", "opt_design", "place_design", "route_design", "write_bitstream"):
                m = re.findall(rf"{paso}: Time \(s\): cpu = [\d:]+ ; elapsed = (\d+):(\d+):(\d+)", texto)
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
    for l in jer.splitlines():   # los bloques del diseño, a cuatro espacios de sangría
        m = re.match(r"\|     (\w+)\s+\|\s+(\S+)\s+\|" + r"\s+(\d+)\s+\|" * 9, l)
        if m:
            v = list(map(int, m.groups()[2:]))
            bloques[m.group(1)] = {"modulo": m.group(2), "lut": v[0], "ff": v[4], "dsp": v[8]}
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", tiempos, re.S)
    celdas = re.findall(r"^CELDA (\S+) (\S+)", log, re.M)
    dirs = re.findall(r"^DIRECCION (\S+) (\S+)\s+(\S+)", log, re.M)
    anchos = re.search(r"^ANCHOS (.*)$", log, re.M)
    puertos = re.search(r"^PUERTOS (.*)$", log, re.M)
    bdj = next((SALIDA / "proyecto").rglob("kv260.bd")).read_text()
    fpl = re.search(r'"PSU__CRL_APB__PL0_REF_CTRL__ACT_FREQMHZ": \{\s*"value": "([\d.]+)"', bdj)
    ev = {"fecha": time.time(), "pl_clk0_real_mhz": float(fpl.group(1)) if fpl else None, "vivado": re.search(r"Vivado v(\d+\.\d+)", log).group(1),
          "segundos_total": seg, "segundos": pasos,
          "lut": uso("CLB LUTs"), "ff": uso("CLB Registers"), "bram": uso("Block RAM Tile"),
          "dsp": uso("DSPs"), "uram": uso("URAM"),
          "bloques": bloques, "celdas": celdas, "direcciones": dirs,
          "anchos_hpm0": anchos.group(1).split() if anchos else None,
          "puertos_ps": puertos.group(1).split() if puertos else None,
          "wns_ns": float(m.group(1)) if m else None, "whs_ns": float(m.group(2)) if m else None,
          "bitstream_bytes": (SALIDA / "kv260.bit").stat().st_size,
          "svg": (SALIDA / "kv260_bd.svg").exists()}
    (EVID / "caminos").mkdir(parents=True, exist_ok=True)
    for nombre in ("util", "util_jerarquia", "tiempos"):
        (EVID / "caminos" / f"13a-kv260-{nombre}.txt").write_text((SALIDA / f"{nombre}.txt").read_text())
    (EVID / "13a-kv260.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps({k: v for k, v in ev.items() if k != "bloques"}, ensure_ascii=False))


def partes():
    d = REPO / ".construccion" / "13-partes"
    d.mkdir(parents=True, exist_ok=True)
    p, _ = vivado(AQUI / "partes.tcl", cwd=d)
    filas = [l.split("|")[1:] for l in p.stdout.splitlines() if l.startswith("PARTE|")]
    res = {}
    for f in filas:
        nombre, *vals = [v.strip() for v in f]
        claves = ["familia", "lut", "ff", "bram36", "dsp", "uram"]
        res[nombre] = dict(zip(claves, vals))
    (EVID / "13-partes.json").write_text(json.dumps({"fecha": time.time(), "partes": res}, indent=1) + "\n")
    print(json.dumps(res, indent=1))


def ip():
    """Puertos AXI y anchos de M_AXI_HPM0_FPD del bloque zynq_ultra_ps_e, leídos de su component.xml."""
    xml = next(banco.VIVADO[-1].parents[1].glob("data/ip/xilinx/zynq_ultra_ps_e_v3_5/component.xml"))
    t = xml.read_text(errors="ignore")
    puertos = sorted(set(re.findall(r"<spirit:name>([MS]_AXI_[A-Z0-9]+_[FL]PD)</spirit:name>", t)))
    lista = re.search(r'PARAM_VALUE.PSU__MAXIGP0__DATA_WIDTH" spirit:choiceRef="(\w+)"', t).group(1)
    bloque = re.search(rf"<spirit:name>{lista}</spirit:name>(.*?)</spirit:choice>", t, re.S).group(1)
    anchos = sorted(int(x) for x in re.findall(r"<spirit:enumeration>(\d+)<", bloque))
    ev = {"ip": "zynq_ultra_ps_e_v3_5", "puertos_axi": puertos, "anchos_hpm0": anchos}
    (EVID / "13-ps-ip.json").write_text(json.dumps(ev, indent=1) + "\n")
    print(ev)


if __name__ == "__main__":
    a = sys.argv[1:] or ["bd", "partes", "ip"]
    if "ip" in a:
        ip()
    if "partes" in a:
        partes()
    if "bd" in a:
        bd()
    if "informes" in a:
        bd(ejecutar=False)
