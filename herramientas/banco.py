"""Banco del libro: simula y sintetiza cada diseño de hdl/ y deja la evidencia en evidencia/NN-nombre.json.

Cada diseño es una carpeta hdl/NN<letra>-nombre/ con un fpga.yaml:

    top: nco                      # módulo Verilog que se sintetiza
    reloj: clk                    # puerto de reloj (para la frecuencia máxima)
    verilog: [rtl/nco.v]          # fuentes Verilog o SystemVerilog
    vhdl: [rtl/nco.vhd]           # opcional: la misma entidad en VHDL-2008 (se simula y se pasa por ghdl --synth)
    parametros: {ANCHO: 16}       # opcional: parámetros para la síntesis
    pruebas: [tb/test_nco.py]     # bancos cocotb; cada uno se ejecuta con Icarus y, si hay vhdl, con GHDL
    familias: [ice40, ecp5, gowin, xilinx, intel, efinix, gatemate, nexus]   # opcional (por defecto, todas)
    frecuencia_mhz: 50            # opcional: objetivo para nextpnr

Qué mide:
  - simulación: pruebas cocotb pasadas y falladas, con Icarus (Verilog) y GHDL (VHDL);
  - síntesis con yosys 0.72 en cada familia: LUT, biestables, acarreo, BRAM y DSP;
  - colocación y rutado con nextpnr en iCE40 UP5K, ECP5 25K y Gowin GW2A-18 (Tang Primer 20K / Tang Nano 20K),
    con frecuencia máxima. Para no depender de las patillas, el núcleo se rodea de un envoltorio de tres patillas
    (clk, sin, sout): las entradas salen de un registro de desplazamiento y las salidas se mezclan en otro;
  - AMD, Intel, Efinix, GateMate y Nexus: solo síntesis (recursos aproximados; la cifra buena la da Vivado,
    Quartus o Efinity, y se anota en MEDIDAS.md).

Uso (desde repo/):  ~/.venvs/fpga/bin/python herramientas/banco.py hdl/43a-nco [--sin-sintesis] [--familias ice40,ecp5]
                    ~/.venvs/fpga/bin/python herramientas/banco.py --todo
"""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parents[1]
BIN = Path(sys.executable).parent
CONSTRUCCION = REPO / ".construccion"
EVIDENCIA = REPO / "evidencia"

# familia: (orden de síntesis de yosys, nextpnr y sus opciones, o None si solo hay síntesis)
FAMILIAS = {
    "ice40": ("synth_ice40 -dsp", ["yowasp-nextpnr-ice40", "--up5k", "--package", "sg48"]),
    "ecp5": ("synth_ecp5", ["yowasp-nextpnr-ecp5", "--25k", "--package", "CABGA381"]),
    "gowin": ("synth_gowin", ["yowasp-nextpnr-himbaechel-gowin", "--device", "GW2A-LV18PG256C8/I7",
                              "--vopt", "family=GW2A-18"]),
    "xilinx": ("synth_xilinx -family xcup", None),          # Zynq UltraScale+ (Kria K26)
    "intel": ("synth_intel_alm -family cyclonev", None),    # Cyclone V (DE10-Nano)
    "efinix": ("synth_efinix", None),
    "gatemate": ("synth_gatemate", None),
    "nexus": ("synth_nexus", None),                         # Lattice CrossLink-NX / Certus-NX
}
# Gowin no coloca solo las patillas: reloj de 27 MHz y dos patillas de la Tang Primer 20K
PATILLAS_GOWIN = 'IO_LOC "clk" H11;\nIO_LOC "sin" C13;\nIO_LOC "sout" A13;\n'
NOMBRE_FAMILIA = {
    "ice40": "Lattice iCE40 UP5K", "ecp5": "Lattice ECP5 25K", "gowin": "Gowin GW2A-18",
    "xilinx": "AMD Zynq UltraScale+", "intel": "Intel Cyclone V", "efinix": "Efinix Trion",
    "gatemate": "Cologne Chip GateMate", "nexus": "Lattice Nexus",
}
# clasificación de las celdas de cada biblioteca en cinco recursos
CLASES = [
    ("bram", r"RAM40|SPRAM|X9B|SPX9|^SDPB|^pROMX9|DP16KD|PDPW16KD|^SP$|^SDPB?$|^DPB?$|^pROM|RAMB(18|36)|M10K|MISTRAL_M(?!UL)|EFX_RAM|CC_BRAM|EBR|LRAM|DP16K|PDP16K|SC16K"),
    ("dsp", r"MAC16|MULT|ALU54|DSP48|MISTRAL_MUL|EFX_MULT|CC_MULT|MULTADDALU|MULTALU"),
    ("ff", r"DFF|^FD|TRELLIS_FF|MISTRAL_FF|EFX_FF|FD1P3|FD1S3"),
    ("acarreo", r"CARRY|CCU2|^ALU$|ARITH|EFX_ADD|CC_ADDF"),
    ("lut", r"LUT|ALUT|TRELLIS_SLICE|RAM16|DPR16|RAM32M|RAM64"),
]


# Límite de recursos del equipo (62 GB): no se arranca un proceso con menos de MIN_DISPONIBLE_GB disponibles, y los
# lanzamientos en paralelo (ocupacion.py) se escalonan ESCALON_S para que la memoria del anterior ya se vea.
MIN_DISPONIBLE_GB = 20
ESCALON_S = 10
_arranque, _cuenta = threading.Lock(), threading.Lock()
_activos, _ultimo = 0, 0.0


def disponible_gb() -> float:
    with open("/proc/meminfo") as f:
        return next(int(l.split()[1]) for l in f if l.startswith("MemAvailable")) / 2**20


def espera_memoria(minimo_gb: float = MIN_DISPONIBLE_GB) -> None:
    avisado = False
    while (d := disponible_gb()) < minimo_gb:
        if not avisado:
            print(f"  esperando memoria: {d:.0f} GB disponibles, hacen falta {minimo_gb}", flush=True)
            avisado = True
        time.sleep(30)


def _ejecutar(orden: list[str], cwd: Path, tiempo: int = 900) -> subprocess.CompletedProcess:
    global _activos, _ultimo
    entorno = dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}")
    with _arranque:
        if _activos:
            time.sleep(max(0.0, _ultimo + ESCALON_S - time.time()))
        espera_memoria()
        with _cuenta:
            _activos += 1
        _ultimo = time.time()
    try:
        return subprocess.run(orden, cwd=cwd, capture_output=True, text=True, timeout=tiempo, env=entorno)
    finally:
        with _cuenta:
            _activos -= 1


def clasificar(celdas: dict[str, int]) -> dict[str, int]:
    r = {c: 0 for c, _ in CLASES}
    for tipo, n in celdas.items():
        for clase, patron in CLASES:
            if re.search(patron, tipo):
                r[clase] += n
                break
    return r


def cargar(diseno: Path) -> dict:
    cfg = yaml.safe_load((diseno / "fpga.yaml").read_text(encoding="utf-8"))
    cfg.setdefault("vhdl", [])
    cfg.setdefault("pruebas", [])
    cfg.setdefault("parametros", {})
    cfg.setdefault("familias", list(FAMILIAS))
    cfg.setdefault("reloj", "clk")
    return cfg


# ---------------------------------------------------------------- simulación
def simular(diseno: Path, cfg: dict) -> dict:
    from cocotb_tools.runner import get_runner
    res = {}
    lenguajes = [("icarus", cfg["verilog"])] + ([("ghdl", cfg["vhdl"])] if cfg["vhdl"] else [])
    for prueba in cfg["pruebas"]:
        mod = Path(prueba).stem
        top = cfg.get("top_prueba", {}).get(mod, cfg["top"])
        for sim, fuentes in lenguajes:
            dir_b = CONSTRUCCION / diseno.name / f"{sim}-{mod}"
            if dir_b.exists():
                shutil.rmtree(dir_b)
            runner = get_runner(sim)
            fuentes_abs = [diseno / f for f in fuentes]
            dir_b.mkdir(parents=True)
            _copiar_datos(diseno, dir_b)
            # cocotb pasa sys.path al simulador como PYTHONPATH: así encuentra el banco y el modelo de este diseño
            rutas = [str(diseno / Path(prueba).parent), str(diseno)]
            sys.path[:0] = rutas
            entorno = {"BANCO_SIM": sim}
            t0 = time.time()
            if sim == "icarus":
                runner.build(sources=fuentes_abs, hdl_toplevel=top, build_dir=dir_b, timescale=("1ns", "1ps"),
                             parameters=cfg.get("parametros_prueba", {}).get(mod, {}), always=True)
                runner.test(hdl_toplevel=top, test_module=mod, build_dir=dir_b,
                            test_dir=dir_b, extra_env=entorno)
            else:
                runner.build(sources=fuentes_abs, hdl_toplevel=top, build_dir=dir_b, build_args=["--std=08"],
                             always=True)
                runner.test(hdl_toplevel=top, test_module=mod, build_dir=dir_b, test_args=["--std=08"],
                            test_dir=dir_b, extra_env=entorno)
            del sys.path[:len(rutas)]
            xml = next(dir_b.rglob("results.xml"), None)
            pas = fal = 0
            if xml:
                for caso in ET.parse(xml).getroot().iter("testcase"):
                    fal += 1 if caso.find("failure") is not None or caso.find("error") is not None else 0
                    pas += 0 if caso.find("failure") is not None or caso.find("error") is not None else 1
            res[f"{mod}/{sim}"] = {"pasan": pas, "fallan": fal, "segundos": round(time.time() - t0, 1)}
    return res


def _copiar_datos(diseno: Path, destino: Path) -> None:
    """Las tablas ($readmemh, textio) y los `include (.vh) se leen desde el directorio de trabajo del simulador o de
    yosys."""
    for f in list(diseno.glob("rtl/*.hex")) + list(diseno.glob("rtl/*.mem")) + list(diseno.glob("rtl/*.vh")):
        shutil.copy(f, destino / f.name)


def ghdl_sintetiza(diseno: Path, cfg: dict) -> dict:
    """La versión VHDL se pasa por ghdl --synth: demuestra que es sintetizable, sin dar recursos."""
    if not cfg["vhdl"]:
        return {}
    dir_b = CONSTRUCCION / diseno.name / "ghdl-synth"
    dir_b.mkdir(parents=True, exist_ok=True)
    _copiar_datos(diseno, dir_b)
    fuentes = [str(diseno / f) for f in cfg["vhdl"]]
    top = cfg.get("top_vhdl", cfg["top"])
    p = _ejecutar(["ghdl", "--synth", "--std=08", f"--workdir={dir_b}", *fuentes, "-e", top], dir_b)
    return {"ghdl_synth": "ok" if p.returncode == 0 else "falla: " + (p.stderr.strip().splitlines() or ["?"])[-1]}


# ---------------------------------------------------------------- síntesis
def _puertos(diseno: Path, cfg: dict, dir_b: Path) -> list[tuple[str, str, int]]:
    js = dir_b / "puertos.json"
    pars = " ".join(f"-set {k} {v}" for k, v in cfg["parametros"].items())
    lectura = "; ".join(f"read_verilog -sv {diseno / f}" for f in cfg["verilog"])
    _ejecutar(["yowasp-yosys", "-q", "-p", f"{lectura}; chparam {pars} {cfg['top']}" if pars else lectura,
               "-p", f"hierarchy -top {cfg['top']}; proc; write_json {js}"], dir_b)
    m = json.loads(js.read_text())["modules"][cfg["top"]]["ports"]
    return [(n, p["direction"], len(p["bits"])) for n, p in m.items()]


def envoltorio(cfg: dict, puertos: list[tuple[str, str, int]]) -> str:
    """Núcleo rodeado de registros de desplazamiento: tres patillas y todos los caminos de registro a registro."""
    reloj = cfg["reloj"]
    ent = [(n, w) for n, d, w in puertos if d == "input" and n != reloj]
    sal = [(n, w) for n, d, w in puertos if d == "output"]
    ni = max(1, sum(w for _, w in ent))
    no = max(1, sum(w for _, w in sal))
    pars = ", ".join(f".{k}({v})" for k, v in cfg["parametros"].items())
    conex, i = [f".{reloj}(clk)"], 0
    for n, w in ent:
        conex.append(f".{n}(si[{i + w - 1}:{i}])")
        i += w
    o = 0
    for n, w in sal:
        conex.append(f".{n}(o[{o + w - 1}:{o}])")
        o += w
    mezcla = "so <= o ^ {so[%d:0], 1'b0};" % (no - 2) if no > 1 else "so <= o;"
    desplaza = f"{{si[{ni - 2}:0], sin}}" if ni > 1 else "sin"
    inst = f"{cfg['top']} {'#(' + pars + ') ' if pars else ''}u ({', '.join(conex)});"
    return f"""module banco_envoltorio(input clk, input sin, output sout);
  reg [{ni - 1}:0] si = 0;
  always @(posedge clk) si <= {desplaza};
  wire [{no - 1}:0] o;
  {inst}
  reg [{no - 1}:0] so = 0;
  always @(posedge clk) {mezcla}
  assign sout = so[{no - 1}];
endmodule
"""


def sintetizar(diseno: Path, cfg: dict, familia: str) -> dict:
    orden, pnr = FAMILIAS[familia]
    dir_b = CONSTRUCCION / diseno.name / familia
    dir_b.mkdir(parents=True, exist_ok=True)
    _copiar_datos(diseno, dir_b)
    lectura = "; ".join(f"read_verilog -sv {diseno / f}" for f in cfg["verilog"])
    pars = " ".join(f"-set {k} {v}" for k, v in cfg["parametros"].items())
    if pars:
        lectura += f"; chparam {pars} {cfg['top']}"
    t0 = time.time()
    # 1) recursos del núcleo solo
    st = dir_b / "stat.json"
    p = _ejecutar(["yowasp-yosys", "-q", "-p", lectura, "-p", f"{orden} -top {cfg['top']}; tee -q -o {st} stat -json"], dir_b)
    if p.returncode != 0 or not st.exists():
        return {"error": (p.stderr or p.stdout).strip().splitlines()[-3:]}
    celdas = json.loads(st.read_text())["design"].get("num_cells_by_type", {})
    celdas = {k: v for k, v in celdas.items() if not re.search(r"IBUF|OBUF|IOBUF|BUFG|GBUF|^IB$|^OB$|^VHI$|^VLO$|_IB$|_OB$|CLKBUF|SB_IO$|^GND$|^VCC$|^INV$", k)}
    r = {"recursos": clasificar(celdas), "celdas": celdas}
    # 2) frecuencia máxima con el envoltorio
    if pnr:
        env = dir_b / "envoltorio.v"
        env.write_text(envoltorio(cfg, _puertos(diseno, cfg, dir_b)))
        red = dir_b / "red.json"
        p = _ejecutar(["yowasp-yosys", "-q", "-p", lectura + f"; read_verilog {env}",
                       "-p", f"{orden} -top banco_envoltorio -json {red}"], dir_b)
        if p.returncode == 0:
            mhz = str(cfg.get("frecuencia_mhz", 50))
            (dir_b / "patillas.cst").write_text(PATILLAS_GOWIN)
            extra = {"ice40": ["--asc", "salida.asc"], "ecp5": ["--textcfg", "salida.config"],
                     "gowin": ["--write", "rutado.json", "--vopt", "cst=patillas.cst"]}[familia]
            p = _ejecutar([*pnr, "--json", str(red), "--freq", mhz, "--seed", "1", *extra], dir_b, tiempo=1800)
            fmax = re.findall(r"Max frequency for clock\s+'[^']*':\s+([\d.]+) MHz", p.stderr)
            r["fmax_mhz"] = float(fmax[-1]) if fmax else None
            if p.returncode != 0:
                r["pnr_error"] = p.stderr.strip().splitlines()[-2:]
    r["segundos"] = round(time.time() - t0, 1)
    return r


# ---------------------------------------------------------------- Vivado (Kria K26)
VIVADO = sorted(Path("/tools").glob("Xilinx*/Vivado/*/bin/vivado"))
PARTE_K26 = "xck26-sfvc784-2LV-c"   # el SOM de la Kria KV260 y KR260


def vivado(diseno: Path, cfg: dict) -> dict:
    """Síntesis e implementación fuera de contexto para el K26 con Vivado: recursos y holgura reales.
    Sin Vivado instalado devuelve {} y el libro marca la cifra como «comprobar en la placa»."""
    if not VIVADO or cfg.get("sin_vivado"):
        return {}
    exe = VIVADO[-1]
    dir_b = CONSTRUCCION / diseno.name / "vivado"
    if dir_b.exists():
        shutil.rmtree(dir_b)
    dir_b.mkdir(parents=True)
    _copiar_datos(diseno, dir_b)
    mhz = cfg.get("vivado_mhz", 300)
    periodo = 1000 / mhz
    gen = " ".join(f"-generic {k}={v}" for k, v in cfg["parametros"].items())
    lecturas = "\n".join(f"read_verilog -sv {diseno / f}" for f in cfg["verilog"])
    (dir_b / "k26.tcl").write_text(f"""set_param general.maxThreads 4
{lecturas}
synth_design -top {cfg['top']} -part {PARTE_K26} -mode out_of_context {gen}
create_clock -period {periodo:.3f} -name clk [get_ports {cfg['reloj']}]
opt_design
place_design
route_design
report_utilization -file util.txt
report_timing_summary -file tiempos.txt
""")
    t0 = time.time()
    p = _ejecutar([str(exe), "-mode", "batch", "-nojournal", "-nolog", "-source", "k26.tcl"], dir_b, tiempo=3600)
    if p.returncode != 0 or not (dir_b / "util.txt").exists():
        return {"error": [l for l in p.stdout.splitlines() if l.startswith("ERROR")][:3] or ["vivado falla"]}
    util = (dir_b / "util.txt").read_text()

    def uso(nombre):
        m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|\s*([\d.]+)", util, re.M)
        return float(m.group(1)) if m else 0
    tiempos = (dir_b / "tiempos.txt").read_text()
    m = re.search(r"WNS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s+(-?[\d.]+).*?\s(-?[\d.]+)\s+\S+\s+\d+\s+\d+\s*$", tiempos, re.S | re.M)
    wns = float(m.group(1)) if m else None
    wpws = float(m.group(3)) if m else None
    version = re.search(r"Vivado v(\d+\.\d+)", p.stdout)
    return {"recursos": {"lut": int(uso("CLB LUTs")), "ff": int(uso("CLB Registers")), "acarreo": int(uso("CARRY8")),
                         "bram": uso("Block RAM Tile"), "dsp": int(uso("DSPs"))},
            "objetivo_mhz": mhz, "wns_ns": wns, "wpws_ns": wpws,
            "cumple": wns is not None and wns >= 0 and (wpws is None or wpws >= 0),
            # orientativa: el libro imprime «cumple a N MHz» (el ancho de pulso de BRAM y DSP no escala con el periodo)
            "fmax_mhz": round(1000 / max(periodo - wns, periodo - (wpws if wpws is not None else wns)), 1)
            if wns is not None else None,
            "vivado": version.group(1) if version else exe.parts[-3], "parte": PARTE_K26,
            "segundos": round(time.time() - t0, 1)}


def banco(diseno: Path, familias: list[str] | None = None, sintesis: bool = True) -> dict:
    cfg = cargar(diseno)
    ev = {"diseno": diseno.name, "top": cfg["top"], "fecha": time.time(), "simulacion": simular(diseno, cfg)}
    ev.update(ghdl_sintetiza(diseno, cfg))
    if sintesis:
        anterior = EVIDENCIA / f"{diseno.name}.json"
        previa = json.loads(anterior.read_text()).get("sintesis", {}) if familias and anterior.exists() else {}
        ev["sintesis"] = {**previa, **{f: sintetizar(diseno, cfg, f) for f in (familias or cfg["familias"]) if f in FAMILIAS}}
        if familias is None or "kria" in familias:
            k = vivado(diseno, cfg)
            if k:
                ev["sintesis"]["kria"] = k
    ev["herramientas"] = {"yosys": "0.72 (YoWASP)", "nextpnr": "0.11 (YoWASP)", "icarus": _version("iverilog", "-V"),
                          "ghdl": _version("ghdl", "--version")}
    EVIDENCIA.mkdir(exist_ok=True)
    anterior = EVIDENCIA / f"{diseno.name}.json"
    if anterior.exists() and not sintesis:   # una pasada solo de simulación conserva la síntesis anterior
        ev["sintesis"] = json.loads(anterior.read_text()).get("sintesis", {})
    anterior.write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return ev


def _version(prog: str, op: str) -> str:
    try:
        return subprocess.run([prog, op], capture_output=True, text=True).stdout.splitlines()[0][:60]
    except Exception:
        return "?"


def resumen(ev: dict) -> str:
    lin = [f"== {ev['diseno']}"]
    for k, v in ev["simulacion"].items():
        lin.append(f"  sim {k}: {v['pasan']} pasan, {v['fallan']} fallan")
    if "ghdl_synth" in ev:
        lin.append(f"  ghdl --synth: {ev['ghdl_synth']}")
    for f, s in ev.get("sintesis", {}).items():
        if "error" in s:
            lin.append(f"  {f}: ERROR {s['error']}")
            continue
        rr = s["recursos"]
        fm = f", Fmax {s['fmax_mhz']} MHz" if s.get("fmax_mhz") else (", sin rutado" if f not in ("ice40", "ecp5", "gowin") else ", RUTADO FALLA")
        if f == "kria":
            lin.append(f"  kria (Vivado {s['vivado']}): LUT {rr['lut']}, FF {rr['ff']}, BRAM {rr['bram']}, DSP {rr['dsp']}, "
                       f"WNS {s['wns_ns']} ns a {s['objetivo_mhz']} MHz ({'cumple' if s['cumple'] else 'NO CUMPLE'})")
            continue
        lin.append(f"  {f}: LUT {rr['lut']}, FF {rr['ff']}, acarreo {rr['acarreo']}, BRAM {rr['bram']}, DSP {rr['dsp']}{fm}")
    return "\n".join(lin)


def fallos(ev: dict) -> list[str]:
    m = [f"simulación {k}: {v['fallan']} fallan" for k, v in ev["simulacion"].items() if v["fallan"] or not v["pasan"]]
    if ev.get("ghdl_synth", "ok") != "ok":
        m.append(f"ghdl --synth: {ev['ghdl_synth']}")
    for f, s in ev.get("sintesis", {}).items():
        if "error" in s or (f in ("ice40", "ecp5", "gowin") and not s.get("fmax_mhz")):
            m.append(f"síntesis {f}: {s.get('error') or s.get('pnr_error') or 'sin frecuencia máxima'}")
    return m


def main(argv: list[str]) -> int:
    sintesis = "--sin-sintesis" not in argv
    familias = None
    if "--familias" in argv:
        familias = argv[argv.index("--familias") + 1].split(",")
    objetivos = [a for a in argv if not a.startswith("--") and (familias is None or a != ",".join(familias))]
    disenos = sorted(p.parent for p in (REPO / "hdl").glob("*/fpga.yaml")) if "--todo" in argv else [REPO / a for a in objetivos]
    malos = 0
    for d in disenos:
        ev = banco(d, familias, sintesis)
        print(resumen(ev))
        f = fallos(ev)
        for x in f:
            print("  NO", x)
        malos += bool(f)
    print(f"{len(disenos) - malos} de {len(disenos)} diseños correctos")
    return 1 if malos else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
