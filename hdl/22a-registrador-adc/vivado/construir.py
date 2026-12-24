"""Construye el producto del capítulo 22 (registrador de señal en la KV260) con Vivado y guarda lo medido.

    ~/.venvs/fpga/bin/python hdl/22a-registrador-adc/vivado/construir.py [N | informes]

Ejecuta construir.tcl en .construccion/22a-kv260/: empaqueta captura_adc (empaqueta.tcl) y monta los pasos 1..N
de producto.tcl (por defecto 8: hasta el bitstream y el XSA). Cada paso se valida y se exporta con
herramientas/bd_exporta.tcl; los JSON se copian a evidencia/bd/22a-pasoK.json. Con N = 8 escribe además
evidencia/22a-kv260.json (tiempos de cada fase, recursos totales y por bloque, WNS y WHS, relojes, M, D y O del
Clocking Wizard, direcciones e interfaces del IP empaquetado) y los informes en evidencia/caminos/22a-kv260-*.txt.
«informes»: vuelve a leer la última ejecución sin lanzar Vivado. Lánzalo bajo el flock y el tope de memoria.
"""
import json
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

SALIDA = REPO / ".construccion" / "22a-kv260"
EVID = REPO / "evidencia"
# intentos anteriores que no llegaron al final (se registran, no se repiten)
INTENTOS = [{"fecha": "2026-12-24 10:12", "orden": "launch_runs impl_1 -jobs 4",
             "resultado": "memoria agotada al sintetizar (tope de 8 GB; el núcleo mató una síntesis fuera de contexto)"}]


def ejecutar(n: int):
    if SALIDA.exists():
        shutil.rmtree(SALIDA)
    SALIDA.mkdir(parents=True)
    banco.espera_memoria()
    t0 = time.time()
    p = subprocess.run([str(banco.VIVADO[-1]), "-mode", "batch", "-nojournal", "-log", "vivado.log",
                        "-source", str(AQUI / "construir.tcl"), "-tclargs", str(SALIDA), str(n)],
                       cwd=SALIDA, capture_output=True, text=True, timeout=7200)
    (SALIDA / "segundos.txt").write_text(str(round(time.time() - t0, 1)))
    (SALIDA / "salida.txt").write_text(p.stdout + p.stderr)
    if p.returncode != 0:
        print(p.stdout[-4000:])
        raise SystemExit("Vivado falla")


def informes():
    log = (SALIDA / "vivado.log").read_text(errors="ignore")
    (EVID / "bd").mkdir(parents=True, exist_ok=True)
    pasos = {}
    for f in sorted(SALIDA.glob("paso*.json")):
        k = int(f.stem[4:])
        shutil.copy(f, EVID / "bd" / f"22a-paso{k}.json")
        pasos[k] = json.loads(f.read_text())["validado"]
    ev = {"fecha": time.time(), "vivado": re.search(r"Vivado v(\d+\.\d+)", log).group(1),
          "pasos_validados": pasos, "intentos_fallidos": INTENTOS,
          "ip_interfaces": re.findall(r"^IPX_INTERFAZ (\S+) (\S+) (\S+)", log, re.M),
          "ip_vlnv": (re.search(r"^IPX_VLNV (\S+)", log, re.M) or [None, None])[1]}
    comp = next((SALIDA / "ip").rglob("component.xml"), None)
    if comp:
        shutil.copy(comp, EVID / "22a-component.xml")
    ult = EVID / "bd" / f"22a-paso{max(pasos)}.json" if pasos else None
    if ult:
        bd = json.loads(ult.read_text())
        cw = next(c for c in bd["celdas"] if c["nombre"] == "reloj")["parametros"]
        ev["clk_wiz"] = {k: cw.get(k) for k in ("PRIM_IN_FREQ", "CLKOUT1_REQUESTED_OUT_FREQ", "CLKOUT1_ACTUAL_FREQ",
                                                 "MMCM_CLKFBOUT_MULT_F", "MMCM_DIVCLK_DIVIDE",
                                                 "MMCM_CLKOUT0_DIVIDE_F", "PRIMITIVE", "CLKOUT1_JITTER",
                                                 "CLKOUT1_PHASE_ERROR")}
        ev["direcciones"] = bd["direcciones"]
    if (SALIDA / "util.txt").exists():
        util = (SALIDA / "util.txt").read_text()
        jer = (SALIDA / "util_jerarquia.txt").read_text()
        tiempos = (SALIDA / "tiempos.txt").read_text()
        fases = {}
        for run, ext in (("synth_1", "*.vds"), ("impl_1", "*.vdi")):
            for f in (SALIDA / "proyecto" / "kv260_registrador.runs" / run).glob(ext):
                t = f.read_text(errors="ignore")
                for paso in ("synth_design", "opt_design", "place_design", "phys_opt_design", "route_design",
                             "write_bitstream"):
                    m = re.findall(rf"{paso}: Time \(s\): cpu = [\d:]+ ; elapsed = (\d+):(\d+):(\d+)", t)
                    if m:
                        h, mi, s = map(int, m[-1])
                        fases[paso] = h * 3600 + mi * 60 + s

        def uso(nombre):
            m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)\s*\|\s*[\d.]+\s*\|\s*[\d.]+\s*\|"
                          rf"\s*([\d.]+)\s*\|", util, re.M)
            return {"usado": float(m.group(1)), "disponible": float(m.group(2))} if m else None
        bloques, cab = {}, None
        for l in jer.splitlines():
            if cab is None and l.startswith("|") and "Total LUTs" in l:
                cab = [c.strip() for c in l.strip("|").split("|")]
                continue
            m = re.match(r"\|     (\w+)\s+\|", l)
            if cab and m:
                fila = dict(zip(cab, [c.strip() for c in l.strip().strip("|").split("|")]))
                bloques[m.group(1)] = {"modulo": fila.get("Module"), "lut": int(fila["Total LUTs"]),
                                       "ff": int(fila["FFs"]),
                                       "bram": float(fila.get("RAMB36", 0)) + float(fila.get("RAMB18", 0)) / 2,
                                       "dsp": int(fila.get("DSP Blocks", 0))}
        m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", tiempos, re.S)
        # holgura por reloj (Intra Clock Table)
        por_reloj = {}
        sec = tiempos.split("Intra Clock Table")[1] if "Intra Clock Table" in tiempos else ""
        for l in sec.splitlines()[4:40]:
            c = l.split()
            if len(c) >= 6 and re.match(r"-?[\d.]+$", c[1]):
                por_reloj[c[0]] = {"wns_ns": float(c[1]), "whs_ns": float(c[5]) if len(c) > 5 and
                                   re.match(r"-?[\d.]+$", c[5]) else None}
        ev.update({"segundos_total": float((SALIDA / "segundos.txt").read_text()), "segundos": fases,
                   "lut": uso("CLB LUTs"), "ff": uso("CLB Registers"), "bram": uso("Block RAM Tile"),
                   "dsp": uso("DSPs"), "bloques": bloques,
                   "wns_ns": float(m.group(1)) if m else None, "whs_ns": float(m.group(2)) if m else None,
                   "por_reloj": por_reloj,
                   "bitstream_bytes": (SALIDA / "registrador.bit").stat().st_size,
                   "xsa_bytes": (SALIDA / "registrador.xsa").stat().st_size,
                   "hwh_bytes": (SALIDA / "registrador.hwh").stat().st_size})
        (EVID / "caminos").mkdir(parents=True, exist_ok=True)
        for nombre in ("util", "util_jerarquia", "tiempos", "relojes"):
            if (SALIDA / f"{nombre}.txt").exists():
                (EVID / "caminos" / f"22a-kv260-{nombre}.txt").write_text((SALIDA / f"{nombre}.txt").read_text())
    (EVID / "22a-kv260.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps({k: v for k, v in ev.items() if k not in ("bloques", "direcciones")}, ensure_ascii=False))


if __name__ == "__main__":
    a = sys.argv[1:]
    if "informes" not in a:
        ejecutar(int(a[0]) if a else 8)
    informes()
