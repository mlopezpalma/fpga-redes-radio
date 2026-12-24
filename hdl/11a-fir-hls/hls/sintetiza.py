"""Ejecuta Vitis HLS 2024.2 sobre fir.cpp y variantes.cpp para el K26 y guarda los informes en evidencia/.

  ~/.venvs/fpga/bin/python hdl/11a-fir-hls/hls/sintetiza.py [central|barrido|parciales|todo]   (desde repo/)
  ~/.venvs/fpga/bin/python hdl/11a-fir-hls/hls/sintetiza.py central soluciones/11-e9-fir-ii2 11-hls-e9

- central: csim, csynth y cosim de fir() a 300 MHz; copia el Verilog y el VHDL generados a rtl/hls/ y escribe
  evidencia/11-hls-fir.json (II, latencia, recursos, cosim).
- barrido: csynth de las variantes (FIR sin segmentar y con II = 1…16, producto escalar en coma flotante a
  100–400 MHz, producto entero con U = 1…8 con y sin partición) → evidencia/11-hls-barrido.json.
Lo que sale de aquí es medida de Vitis HLS (estimación de csynth y simulación de cosim), no de la placa.
"""
import json
import random
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HLS = Path(__file__).resolve().parent
DISENO = HLS.parent
REPO = DISENO.parents[1]
sys.path.insert(0, str(DISENO))
import modelo  # noqa: E402

CONSTR = REPO / ".construccion" / "11-hls"
EVID = REPO / "evidencia"
PARTE = "xck26-sfvc784-2LV-c"
VITIS = "/tools/Xilinx2/Vitis_HLS/2024.2"


def vectores(n=2000, semilla=11, mod=modelo):
    """Entrada aleatoria con semilla fija, un escalón y una saturación; salida del modelo."""
    rng = random.Random(semilla)
    xs = [rng.randrange(-32768, 32768) for _ in range(n - 64)] + [32767] * 32 + [-32768] * 32
    ys = mod.fir(xs)
    return f"{n}\n" + "".join(f"{x} {y}\n" for x, y in zip(xs, ys))


def ejecuta(nombre, top, fuentes, mhz=300, cflags="", pasos=("csynth",), tb=None, origen=HLS, mod=modelo):
    d = CONSTR / nombre
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    for f in ["fir.h", "fir_coef.h", *fuentes] + ([tb] if tb else []):
        shutil.copy(origen / f, d / f)
    if tb:
        (d / "vectores.dat").write_text(vectores(mod=mod))
    fl = f' -cflags "{cflags}"' if cflags else ""
    tcl = [f"open_project -reset prj", f"set_top {top}"]
    tcl += [f"add_files {f}{fl}" for f in fuentes]
    if tb:
        tcl.append(f"add_files -tb {tb} -cflags \"-I.\"")
        tcl.append("add_files -tb vectores.dat")
    tcl += ["open_solution -reset sol -flow_target vivado", f"set_part {PARTE}",
            f"create_clock -period {1000 / mhz:.3f} -name ap_clk", "config_rtl -reset all"]
    tcl += {"csim": ["csim_design"], "csynth": ["csynth_design"],
            "cosim": ["cosim_design -rtl verilog -trace_level port"]}.keys() and \
        [{"csim": "csim_design", "csynth": "csynth_design",
          "cosim": "cosim_design -rtl verilog"}[p] for p in pasos]
    tcl.append("exit")
    (d / "run.tcl").write_text("\n".join(tcl) + "\n")
    t0 = time.time()
    p = subprocess.run(f"source {VITIS}/settings64.sh && vitis_hls -f run.tcl", shell=True, cwd=d,
                       executable="/bin/bash", capture_output=True, text=True, timeout=3600)
    (d / "salida.log").write_text(p.stdout + p.stderr)
    r = informe(d / "prj" / "sol", top)
    r.update({"top": top, "mhz": mhz, "cflags": cflags, "segundos": round(time.time() - t0, 1),
              "codigo": p.returncode})
    if "csim" in pasos:
        m = re.search(r"(\d+) muestras, (\d+) errores", p.stdout)
        r["csim"] = {"muestras": int(m.group(1)), "errores": int(m.group(2))} if m else "falla"
    if "cosim" in pasos:
        r["cosim"] = cosim(d / "prj" / "sol", p.stdout)
    avisos = [l for l in p.stdout.splitlines() if re.search(r"HLS 200-88[05]|II Violation|Unable to schedule", l)]
    r["avisos"] = [re.sub(r"\s+", " ", a)[:220] for a in avisos[:4]]
    return r


def informe(sol, top):
    xml = sol / "syn" / "report" / "csynth.xml"
    if not xml.exists():
        return {"error": "sin csynth.xml"}
    raiz = ET.parse(xml).getroot()
    pe = raiz.find("PerformanceEstimates")
    lat = pe.find("SummaryOfOverallLatency")
    t = pe.find("SummaryOfTimingAnalysis")
    rec = raiz.find("AreaEstimates/Resources")
    def num(e, k):
        v = e.findtext(k)
        try:
            return int(v)
        except (TypeError, ValueError):
            return v
    r = {"latencia_ciclos": num(lat, "Best-caseLatency"), "latencia_peor": num(lat, "Worst-caseLatency"),
         "intervalo": num(lat, "Interval-min"), "intervalo_max": num(lat, "Interval-max"),
         "periodo_estimado_ns": float(t.findtext("EstimatedClockPeriod")),
         "recursos": {k.lower(): num(rec, k) for k in ["LUT", "FF", "DSP", "BRAM_18K", "URAM"]}}
    # bucles: II, profundidad y número de iteraciones (informe detallado)
    bucles = {}
    for e in raiz.iter():
        if e.find("PipelineII") is not None or e.find("PipelineDepth") is not None:
            if e.tag in ("SummaryOfOverallLatency",):
                continue
            bucles[e.tag] = {k: num(e, k) for k in ["TripCount", "Latency", "IterationLatency",
                                                   "PipelineII", "PipelineDepth"] if e.find(k) is not None}
    r["bucles"] = bucles
    # II y profundidad del pipeline de la función (informe de rendimiento en texto)
    rpt = sol / "syn" / "report" / f"{top}_csynth.rpt"
    if rpt.exists():
        r["informe"] = str(rpt.relative_to(REPO))
    # módulos generados: el nombre lleva la latencia del operador (fadd_32ns_32ns_32_8_… = 8 etapas)
    r["modulos"] = sorted(f.stem for f in (sol / "syn" / "verilog").glob("*.v"))
    return r


def cosim(sol, salida):
    rpt = sol / "sim" / "report" / f"fir_cosim.rpt"
    r = {"pasa": "*** C/RTL co-simulation finished: PASS ***" in salida}
    if rpt.exists():
        lin = [l for l in rpt.read_text().splitlines() if "Verilog" in l and "|" in l]
        if lin:
            c = [x.strip() for x in lin[0].split("|") if x.strip()]
            r["fila"] = c
    return r


def central(diseno=DISENO, evid="11-hls-fir"):
    """csim, csynth y cosim del fir() de diseno/hls; copia el RTL a diseno/rtl/hls y reescribe su fpga.yaml."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("modelo_sol", diseno / "modelo.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    r = ejecuta(evid, "fir", ["fir.cpp"], pasos=("csim", "csynth", "cosim"), tb="fir_tb.cpp",
                origen=diseno / "hls", mod=mod)
    sol = CONSTR / evid / "prj" / "sol"
    destino = diseno / "rtl" / "hls"
    if destino.exists():
        shutil.rmtree(destino)
    destino.mkdir(parents=True)
    for leng in ("verilog", "vhdl"):
        for f in sorted((sol / "syn" / leng).glob("*")):
            if f.suffix in (".v", ".vhd"):
                shutil.copy(f, destino / f.name)
    r["rtl"] = sorted(f.name for f in destino.iterdir())
    r["fecha"] = time.strftime("%Y-%m-%d")
    r["vitis_hls"] = "2024.2"
    (EVID / f"{evid}.json").write_text(json.dumps(r, indent=1, ensure_ascii=False) + "\n")
    # fpga.yaml: primero los submódulos, luego fir y el envoltorio (GHDL analiza en orden)
    def lista(ext):
        subs = sorted(f for f in r["rtl"] if f.endswith(ext) and f != "fir" + ext)
        return [f"rtl/hls/{f}" for f in subs] + [f"rtl/hls/fir{ext}", f"rtl/fir_hls{ext}"]
    def yaml_lista(xs):
        return "[" + ",\n  ".join(", ".join(xs[i:i + 3]) for i in range(0, len(xs), 3)) + "]"
    y = diseno / "fpga.yaml"
    viejo = y.read_text() if y.exists() else ""
    resto = "".join(l + "\n" for l in viejo.splitlines()
                    if re.match(r"^(pruebas|frecuencia_mhz|vivado_mhz|familias):", l))
    y.write_text(f"top: fir_hls\nreloj: clk\nverilog: {yaml_lista(lista('.v'))}\n"
                 f"vhdl: {yaml_lista(lista('.vhd'))}\n" + resto)
    print(json.dumps({k: v for k, v in r.items() if k not in ("bucles", "rtl")}, ensure_ascii=False))


def parciales():
    trabajos = [(f"floatk-{k}", "prod_float_k", ["variantes.cpp"], 300, f"-DK={k}") for k in (1, 2, 4, 8)]
    with ThreadPoolExecutor(4) as ex:
        res = dict(zip([t[0] for t in trabajos],
                       ex.map(lambda t: ejecuta(t[0], t[1], t[2], mhz=t[3], cflags=t[4]), trabajos)))
    previo = json.loads((EVID / "11-hls-barrido.json").read_text())
    previo.update(res)
    (EVID / "11-hls-barrido.json").write_text(json.dumps(previo, indent=1, ensure_ascii=False) + "\n")
    for k, v in res.items():
        print(k, v.get("intervalo"), v.get("latencia_ciclos"), v.get("recursos"), v.get("bucles"), v.get("avisos"))


def barrido():
    trabajos = [("fir-sec", "fir_secuencial", ["variantes.cpp"], 300, "")]
    trabajos += [(f"fir-ii{ii}", "fir", ["fir.cpp"], 300, f"-DFIR_II={ii}") for ii in (1, 2, 4, 8, 16)]
    trabajos += [(f"fir-comp{ii}", "fir_compartido", ["variantes.cpp"], 300, f"-DFIR_II={ii}")
                 for ii in (2, 4, 8, 16)]
    trabajos += [(f"float-{f}", "prod_float", ["variantes.cpp"], f, "") for f in (100, 200, 300, 400)]
    for u in (1, 2, 4, 8):
        trabajos.append((f"int-u{u}", "prod_int", ["variantes.cpp"], 300, f"-DU={u}"))
        if u > 1:
            trabajos.append((f"int-u{u}-parte", "prod_int", ["variantes.cpp"], 300, f"-DU={u} -DPARTE"))
    with ThreadPoolExecutor(4) as ex:
        res = dict(zip([t[0] for t in trabajos],
                       ex.map(lambda t: ejecuta(t[0], t[1], t[2], mhz=t[3], cflags=t[4]), trabajos)))
    res["fecha"] = time.strftime("%Y-%m-%d")
    res["vitis_hls"] = "2024.2"
    (EVID / "11-hls-barrido.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n")
    for k, v in res.items():
        if isinstance(v, dict):
            print(k, v.get("intervalo"), v.get("latencia_ciclos"), v.get("recursos"), v.get("avisos"))


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que in ("central", "todo"):
        central(*( [REPO / sys.argv[2], sys.argv[3]] if len(sys.argv) > 3 else []))
    if que in ("barrido", "todo"):
        barrido()
    if que in ("parciales", "barrido", "todo"):
        parciales()
