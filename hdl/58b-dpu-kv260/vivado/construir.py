"""Construye el diseño de bloques de 58b (la DPU en la KV260) con Vivado y guarda lo medido (capítulo 58).

    DPU_IP=<carpeta DPUCZDX8G_v4_1_0>[:<otra>] ~/.venvs/fpga/bin/python hdl/58b-dpu-kv260/vivado/construir.py [bd|todo|informes]

La IP de la DPU tiene la licencia de AMD y no está en el repositorio: se copia de DPU_IP a
.construccion/58b-kv260/ip/ (fuera del repositorio publicado). En la copia de Manuel la IP 4.1 está repartida
en dos carpetas (dputest_2_6apr24/src/dpu_ip y dputest_2_6apr24_kernels/src/dpu_ip): DPU_IP admite varias,
separadas por «:», y las une. «bd»: construye y valida el diseño de bloques.
«todo»: hasta el bitstream, el .hwh, el .xsa y el arch.json. «informes»: vuelve a leer los informes sin Vivado.
«fallo»: si no llegó al bitstream, escribe la evidencia de hasta dónde llegó y por qué paró.
Escribe evidencia/58b-kv260.json: tiempo de cada fase, recursos totales y por bloque, WNS y WHS por reloj,
direcciones, la huella del arch.json y el pico de memoria del cgroup en el que corre (systemd-run … MemoryMax).
Se lanza bajo el flock de Vivado y con tope de memoria (CLAUDE.md del vault).
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]
SALIDA = REPO / ".construccion" / "58b-kv260"
EVID = REPO / "evidencia"
VIVADO = sorted(Path("/tools").glob("Xilinx*/Vivado/2024.2/bin/vivado"))


def cgroup():
    """Carpeta del cgroup v2 de este proceso (el scope de systemd-run)."""
    rel = Path("/proc/self/cgroup").read_text().strip().split("::", 1)[1]
    return Path("/sys/fs/cgroup") / rel.lstrip("/")


def memoria():
    cg = cgroup()
    r = {"cgroup": str(cg)}
    for f, k in (("memory.peak", "pico_bytes"), ("memory.max", "tope")):
        try:
            r[k] = (cg / f).read_text().strip()
        except OSError:
            r[k] = None
    try:
        ev = dict(l.split() for l in (cg / "memory.events").read_text().splitlines())
        r["oom_kill"] = int(ev.get("oom_kill", 0))
    except OSError:
        r["oom_kill"] = None
    return r


def construir(modo):
    ips = [Path(x).resolve() for x in os.environ["DPU_IP"].split(":")]
    destino = SALIDA / "ip" / ips[0].name
    SALIDA.mkdir(parents=True, exist_ok=True)
    shutil.rmtree(destino, ignore_errors=True)
    for ip in ips:
        shutil.copytree(ip, destino, dirs_exist_ok=True)
    mem = memoria()
    if mem["tope"] in (None, "max"):
        raise SystemExit("sin tope de memoria: lánzalo con systemd-run --user --scope -p MemoryMax=…")
    t0 = time.time()
    args = [str(VIVADO[-1]), "-mode", "batch", "-nojournal", "-log", "vivado.log",
            "-source", str(AQUI / "kv260_dpu_bd.tcl"), "-tclargs", str(SALIDA / "ip"), str(SALIDA)]
    if modo == "bd":
        args.append("bd")
    p = subprocess.run(args, cwd=SALIDA, capture_output=True, text=True, timeout=6 * 3600)
    (SALIDA / f"segundos_{modo}.txt").write_text(str(round(time.time() - t0, 1)))
    mem = memoria()
    (SALIDA / f"memoria_{modo}.json").write_text(json.dumps(mem))
    print("memoria:", mem)
    if p.returncode != 0:
        print(p.stdout[-4000:])
        estado = "memoria" if mem.get("oom_kill") else "falla"
        raise SystemExit(f"Vivado {estado} (código {p.returncode})")
    if modo == "todo" and not (SALIDA / "kv260_dpu.bit").exists():
        raise SystemExit("Vivado termina sin bitstream")


def por_reloj(tiempos):
    """WNS y WHS de cada reloj, de la tabla «Intra Clock Table» de report_timing_summary."""
    bloque = tiempos.split("Intra Clock Table", 1)[1].split("Inter Clock Table", 1)[0]
    r = {}
    for l in bloque.splitlines():
        c = l.split()
        if len(c) >= 9 and re.fullmatch(r"-?\d+\.\d+", c[1]):
            r[c[0]] = {"wns_ns": float(c[1]), "whs_ns": float(c[5])}
    return r


def periodos(tiempos):
    bloque = tiempos.split("Clock Summary", 1)[1].split("Intra Clock Table", 1)[0]
    r = {}
    for l in bloque.splitlines():
        c = l.split()
        if len(c) >= 4 and "{" in l and re.fullmatch(r"\d+\.\d+", c[-2]):
            r[c[0]] = float(c[-2])     # columnas: reloj, forma de onda, periodo (ns), frecuencia (MHz)
    return r


def informes():
    log = (SALIDA / "vivado.log").read_text(errors="ignore")
    pasos = {}
    runs = SALIDA / "proyecto" / "kv260_dpu.runs"
    for f in [*runs.glob("*synth_1/*.vds"), *runs.glob("impl_1/*.vdi")]:
        t = f.read_text(errors="ignore")
        for paso in ("synth_design", "opt_design", "place_design", "phys_opt_design", "route_design",
                     "write_bitstream"):
            m = re.findall(rf"{paso}: Time \(s\): cpu = [\d:]+ ; elapsed = (\d+):(\d+):(\d+) \. Memory "
                           rf"\(MB\): peak = ([\d.]+)", t)
            if m:
                h, mi, s, pk = m[-1]
                clave = paso if f.parent.name in ("synth_1", "impl_1") else f"{paso}:{f.parent.name}"
                pasos[clave] = {"s": int(h) * 3600 + int(mi) * 60 + int(s), "pico_mb": float(pk)}
    util = (SALIDA / "util.txt").read_text()
    jer = (SALIDA / "util_jerarquia.txt").read_text()
    tiempos = (SALIDA / "tiempos.txt").read_text()

    def uso(nombre):
        m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)\s*\|\s*[\d.]+\s*\|\s*[\d.]+\s*\|"
                      rf"\s*([\d.]+)\s*\|", util, re.M)
        return {"usado": float(m.group(1)), "disponible": float(m.group(2))} if m else None
    bloques, cab = {}, None
    for l in jer.splitlines():
        if cab is None and l.startswith("|") and "Total LUTs" in l:
            cab = [c.strip() for c in l.strip("|").split("|")]
            continue
        m = re.match(r"\|     (\w+)\s+\|", l)   # los bloques del diseño, a cuatro espacios de sangría
        if cab and m:
            fila = dict(zip(cab, [c.strip() for c in l.strip().strip("|").split("|")]))
            bloques[m.group(1)] = {"modulo": fila.get("Module"), "lut": int(fila["Total LUTs"]),
                                   "ff": int(fila["FFs"]), "bram36": float(fila.get("RAMB36", 0)) +
                                   float(fila.get("RAMB18", 0)) / 2, "uram": int(fila.get("URAM", 0)),
                                   "dsp": int(fila.get("DSP Blocks", 0))}
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", tiempos, re.S)
    arch = SALIDA / "arch.json"
    # memoria_todo_8G.json: el primer intento, con MemoryMax=8G, si el núcleo lo mató por memoria
    mem = {f.stem.removeprefix("memoria_"): json.loads(f.read_text()) for f in SALIDA.glob("memoria_*.json")}
    ev = {"fecha": time.time(), "vivado": re.search(r"Vivado v(\d+\.\d+)", log).group(1),
          "dpu": re.search(r"^DPU (.+)$", log, re.M).group(1),
          "segundos_total": float((SALIDA / "segundos_todo.txt").read_text()), "fases": pasos,
          "memoria": mem,
          "lut": uso("CLB LUTs"), "ff": uso("CLB Registers"), "bram36": uso("Block RAM Tile"),
          "uram": uso("URAM"), "dsp": uso("DSPs"), "bloques": bloques,
          "relojes_periodo_ns": periodos(tiempos), "relojes": por_reloj(tiempos),
          "wns_ns": float(m.group(1)) if m else None, "whs_ns": float(m.group(2)) if m else None,
          "celdas": re.findall(r"^CELDA (\S+) (\S+)", log, re.M),
          "direcciones": re.findall(r"^DIRECCION (\S+) (\S+) (\S+)\s+(\S+)", log, re.M),
          "ip_estado": (SALIDA / "ip_estado.txt").read_text(errors="ignore")[-3000:],
          "avisos_ip": sorted(set(re.findall(r"^(?:CRITICAL WARNING|WARNING): \[(?:IP_Flow|BD) [^\n]{0,160}",
                                             log, re.M)))[:30],
          "arch_json": json.loads(arch.read_text()) if arch.exists() else None,
          "bitstream_bytes": (SALIDA / "kv260_dpu.bit").stat().st_size,
          "xsa_bytes": (SALIDA / "kv260_dpu.xsa").stat().st_size,
          "referencia_vitis_2024": referencia_vitis()}
    (EVID / "caminos").mkdir(parents=True, exist_ok=True)
    for nombre in ("util", "util_jerarquia", "tiempos"):
        (EVID / "caminos" / f"58b-kv260-{nombre}.txt").write_text((SALIDA / f"{nombre}.txt").read_text())
    (EVID / "58b-kv260.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps({k: v for k, v in ev.items() if k not in ("bloques", "ip_estado")}, ensure_ascii=False))
    print(json.dumps(ev["bloques"], ensure_ascii=False))


# La construcción por el camino de Vitis que Manuel hizo en abril de 2024 (Vivado 2022.2, la misma DPU B4096
# con 48 UltraRAM a 300/600 MHz en la KV260). Se leen sus informes, sin tocarlos, como referencia medida.
VITIS_2024 = Path(os.environ.get("DPU_TRD", "/media/manuel/MLP_Passport/DPUCZDX8G_3/DPUCZDX8G")) / \
    "prj/Vitis/binary_container_1/reports/link/imp"


def referencia_vitis():
    d = VITIS_2024
    if not d.exists():
        return None
    k = (d / "impl_1_kernel_util_placed.rpt").read_text()
    fila = re.search(r"^\|\s+DPUCZDX8G_1\s+\|(.+)\|$", k, re.M).group(1).split("|")
    num = [int(re.match(r"\s*(\d+)", c).group(1)) for c in fila]
    util = (d / "impl_1_full_util_routed.rpt").read_text()
    t = (d / "impl_1_system_wrapper_timing_summary_routed.rpt").read_text()
    def uso(nombre):
        m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)\s*\|", util, re.M)
        return float(m.group(1))
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+)", t, re.S)
    return {"fuente": str(d), "vivado": re.search(r"Vivado v\.(\d+\.\d+)", util).group(1),
            "dpu": dict(zip(("lut", "lut_mem", "ff", "bram36", "uram", "dsp"), num)),
            "total": {"lut": uso("CLB LUTs"), "ff": uso("CLB Registers"), "bram36": uso("Block RAM Tile"),
                      "uram": uso("URAM"), "dsp": uso("DSPs")},
            "periodos_ns": periodos(t), "relojes": por_reloj(t),
            "wns_ns": float(m.group(1)), "whs_ns": float(m.group(2))}


def fallo():
    """Evidencia cuando la construcción no llega al bitstream: qué se hizo, hasta dónde y por qué paró."""
    log = (SALIDA / "vivado.log").read_text(errors="ignore")
    runs = SALIDA / "proyecto" / "kv260_dpu.runs"
    ooc = {}
    for r in sorted(runs.glob("*_synth_1")):
        t = (r / "runme.log").read_text(errors="ignore") if (r / "runme.log").exists() else ""
        fases = re.findall(r"^(Finished [^:]+?) : Time \(s\): cpu = [\d:]+ ; elapsed = (\d+):(\d+):(\d+) \. "
                           r"Memory \(MB\): peak = ([\d.]+)", t, re.M)
        ult = fases[-1] if fases else None
        ooc[r.name] = {"estado": "memoria" if "Killed" in t else
                       ("ok" if "synth_design completed successfully" in t else "sin terminar"),
                       "ultima_fase": ult[0] if ult else None,
                       "s": int(ult[1]) * 3600 + int(ult[2]) * 60 + int(ult[3]) if ult else None,
                       "pico_mb_vivado": float(ult[4]) if ult else None,
                       "procesos": (re.search(r"maximum of (\d+) processes", t) or [None, None])[1]}
    mem = {f.stem.removeprefix("memoria_"): json.loads(f.read_text()) for f in SALIDA.glob("memoria_*.json")}
    seg = {f.stem.removeprefix("segundos_"): float(f.read_text()) for f in SALIDA.glob("segundos_*.txt")}
    arch = next(iter((SALIDA / "proyecto").rglob("kv260_dpu_dpu_0/arch.json")), None)
    ev = {"fecha": time.time(), "estado": "memoria",
          "resultado": "memoria agotada al sintetizar (síntesis fuera de contexto de la DPU)",
          "vivado": re.search(r"Vivado v(\d+\.\d+)", log).group(1),
          "dpu": re.search(r"^DPU (.+)$", log, re.M).group(1),
          "validado": "validate_bd_design" in log and "ERROR: [BD" not in log,
          "intentos": {k: {"tope_bytes": int(v["tope"]), "pico_bytes": int(v["pico_bytes"]),
                           "oom_kill": v["oom_kill"]} for k, v in mem.items() if k.startswith("todo")},
          "segundos": seg, "sintesis_ooc": ooc,
          "celdas": re.findall(r"^CELDA (\S+) (\S+)", log, re.M),
          "direcciones": re.findall(r"^DIRECCION (\S+) (\S+) (\S+)\s+(\S+)", log, re.M),
          "ip_estado": (SALIDA / "ip_estado.txt").read_text(errors="ignore")[-3000:],
          "arch_json": json.loads(arch.read_text()) if arch else None,
          "referencia_vitis_2024": referencia_vitis()}
    (EVID / "58b-kv260.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps({k: v for k, v in ev.items() if k not in ("ip_estado", "direcciones")}, ensure_ascii=False,
                     indent=1))


if __name__ == "__main__":
    modo = (sys.argv[1:] or ["todo"])[0]
    if modo == "fallo":
        fallo()
        sys.exit()
    if modo != "informes":
        construir(modo)
    if modo != "bd":
        informes()
