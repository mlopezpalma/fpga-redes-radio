"""Experimento de los capítulos 17 y 18: un modelo local genera cada diseño desde su prompt y el banco del libro lo juzga.

Para cada entrada de ia/prompts/*.json (y de ia/prompts.json si su id no está en las otras), cada modelo de MODELOS y
cada semilla:
  1. el modelo recibe solo el prompt y, si el prompt dice «adjuntos», los ficheros que nombra (bancos de tb/, modelo.py,
     cabeceras), nunca el RTL del libro: lo mismo que tendría un lector;
  2. el código se copia a ia/generado/<modelo>/<id>/semilla-S/intento-K/, dentro de un repositorio mínimo con el
     fpga.yaml y el banco del diseño original; se sustituyen solo las fuentes que definen el módulo pedido;
  3. se simula con banco.simular() de herramientas/banco.py (el mismo banco que `banco.py --sin-sintesis`, con su
     carpeta de construcción aparte para no pisar la evidencia del libro);
  4. si falla, se le devuelven al modelo los errores del compilador y del simulador, hasta INTENTOS - 1 veces;
  5. si pasa, se sintetiza en ECP5 (yosys y nextpnr, como el banco) para comparar recursos con el diseño humano.

Reanudable: una tripleta (modelo, id, semilla) con registro.json completo no se repite. Los prompts que se añadan después
(capítulos 53-60) se ejecutan con la misma orden. Resultados: ia/resultados.json y evidencia/17-ia-experimento.json.

Uso (desde repo/):
  ~/.venvs/fpga/bin/python ia/experimento.py                       # todo lo que falte (semillas 1, 2 y 3)
  ~/.venvs/fpga/bin/python ia/experimento.py --semillas 1 --ids 43b-cordic,26a-fir --modelos qwen2.5-7b
  ~/.venvs/fpga/bin/python ia/experimento.py --resumen             # solo rehace resultados.json
  ~/.venvs/fpga/bin/python ia/experimento.py --reclasifica         # rehace los tipos de fallo sin generar de nuevo
"""
from __future__ import annotations

import itertools
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
IA = REPO / "ia"
GENERADO = IA / "generado"
CONSTR = REPO / ".construccion" / "ia"
BIN = Path(sys.executable).parent
PY_FPGA = sys.executable

OLLAMA = "http://localhost:11434/api/chat"
MODELOS = {"qwen2.5-7b": "qwen2.5:7b-instruct", "llama3.1-8b": "llama3.1:latest"}
# condiciones declaradas en el capítulo 17: iguales para todos los prompts
OPCIONES = {"temperature": 0.5, "top_p": 0.95, "num_ctx": 16384, "num_predict": 6144}
SEMILLAS = [1, 2, 3]
INTENTOS = 4            # el primero y hasta tres con los errores devueltos
MAX_ERRORES = 2500      # caracteres de errores que se devuelven al modelo

SISTEMA = {
    "verilog": "Eres un ingeniero de FPGA. Responde con el código completo en Verilog sintetizable en un único bloque "
               "```verilog```, con todos los módulos que haga falta escribir, y sin nada fuera del bloque.",
    "vhdl": "Eres un ingeniero de FPGA. Responde con el código completo en VHDL-2008 en un único bloque ```vhdl```, "
            "con todos los paquetes y entidades que haga falta escribir, y sin nada fuera del bloque.",
    "amaranth": "Eres un ingeniero de FPGA. Responde con un único programa Python completo en un bloque ```python``` "
                "que, ejecutado desde la carpeta del diseño, escriba el fichero Verilog pedido. Nada fuera del bloque.",
    "hls": "Eres un ingeniero de FPGA. Responde con el fichero C++ completo de la función pedida (fir.cpp) en un único "
           "bloque ```cpp```, sin el banco de prueba y sin nada fuera del bloque.",
}


# ---------------------------------------------------------------- prompts
def prompts() -> list[dict]:
    lista, vistos = [], set()
    for f in sorted((IA / "prompts").glob("*.json")):
        for e in json.loads(f.read_text(encoding="utf-8")):
            if e["id"] not in vistos:
                vistos.add(e["id"])
                lista.append(e)
    antiguo = IA / "prompts.json"
    if antiguo.exists():
        for e in json.loads(antiguo.read_text(encoding="utf-8")):
            if e["id"] not in vistos:
                vistos.add(e["id"])
                lista.append(e)
    return sorted(lista, key=lambda e: (int(e["capitulo"]), e["id"]))


def lenguaje(p: str) -> str:
    cab = p[:90]
    if "VHDL" in cab:
        return "vhdl"
    if "Amaranth" in cab:
        return "amaranth"
    if "HLS" in cab or "C++" in cab:
        return "hls"
    return "verilog"


def adjuntos(e: dict) -> list[tuple[str, str]]:
    """Ficheros que el prompt nombra y que un lector adjuntaría: bancos, modelo y cabeceras; nunca rtl/ ni la solución."""
    p = e["prompt"]
    if "adjunt" not in p:
        return []
    diseno = REPO / e["banco"]
    nombres = re.findall(r"[\w./-]+\.(?:py|h|cpp)\b", p)
    base_modelo = diseno
    res, vistos = [], set()
    for n in nombres:
        cands = [REPO / n] if n.startswith("hdl/") else [diseno / n, diseno / "tb" / n, diseno / "hls" / n]
        for c in cands:
            if c.is_file() and "/rtl/" not in str(c) and c.name not in ("fir.cpp",) and c not in vistos:
                vistos.add(c)
                res.append((n, c.read_text(encoding="utf-8")))
                if n.startswith("hdl/"):
                    base_modelo = c.parents[1]
                break
    mod = base_modelo / "modelo.py"
    if ("modelo.py" in p or "modelo" in p) and mod.is_file() and mod not in vistos:
        res.append(("modelo.py", mod.read_text(encoding="utf-8")))
    return res


def mensaje_inicial(e: dict) -> str:
    texto = e["prompt"]
    adj = adjuntos(e)
    if adj:
        texto += "\n\nAdjuntos:\n"
        for n, c in adj:
            leng = "python" if n.endswith(".py") else "cpp"
            texto += f"\n--- {n} ---\n```{leng}\n{c}\n```\n"
    return texto


# ---------------------------------------------------------------- modelo local
def pide(modelo: str, mensajes: list[dict], semilla: int) -> dict:
    cuerpo = {"model": MODELOS[modelo], "messages": mensajes, "stream": False,
              "options": {**OPCIONES, "seed": semilla}}
    req = urllib.request.Request(OLLAMA, data=json.dumps(cuerpo).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time()
    with urllib.request.urlopen(req, timeout=1800) as r:
        d = json.loads(r.read())
    return {"texto": d["message"]["content"], "segundos": round(time.time() - t0, 1),
            "tokens": d.get("eval_count", 0), "tokens_prompt": d.get("prompt_eval_count", 0)}


ETIQUETAS = {"verilog": ("verilog", "systemverilog", "v", "sv", ""), "vhdl": ("vhdl", "vhd", ""),
             "amaranth": ("python", "py", ""), "hls": ("cpp", "c++", "c", "")}


def extrae(texto: str, leng: str) -> str:
    bloques = re.findall(r"```([\w+]*)[^\n]*\n(.*?)```", texto, re.S)
    buenos = [c for etq, c in bloques if etq.lower() in ETIQUETAS[leng]]
    if not buenos:
        return texto if not bloques else max((c for _, c in bloques), key=len)
    if leng in ("verilog", "vhdl"):
        # a veces reparte los módulos en varios bloques, o repite uno corregido: de atrás adelante, cada módulo una vez
        elegidos, vistos = [], set()
        for c in reversed(buenos):
            m = modulos(c)
            if m and not m & vistos:
                elegidos.insert(0, c)
                vistos |= m
        return "\n".join(elegidos) if elegidos else max(buenos, key=len)
    return max(buenos, key=len)


# ---------------------------------------------------------------- copia aislada
def _sin_comentarios(t: str) -> str:
    t = re.sub(r"/\*.*?\*/", "", t, flags=re.S)
    return re.sub(r"//[^\n]*|--[^\n]*", "", t)


def modulos(t: str) -> set[str]:
    t = _sin_comentarios(t)
    return set(re.findall(r"^\s*module\s+(\w+)", t, re.M)) | \
        {m.lower() for m in re.findall(r"^\s*(?:entity|package)\s+(\w+)\s+is", t, re.M | re.I)}


def objetivo(e: dict, cfg: dict, leng: str) -> str:
    """Módulo que pide el prompt: el primero de los definidos en rtl/ del diseño que aparece nombrado en él."""
    diseno = REPO / e["banco"]
    lista = cfg.get("vhdl", []) if leng == "vhdl" else cfg["verilog"]
    cands = []
    for f in lista:
        if f.startswith("rtl/") and (diseno / f).is_file():
            cands += [m for m in modulos((diseno / f).read_text(encoding="utf-8", errors="replace"))]
    pos = [(m.start(), n) for n in cands for m in [re.search(rf"\b{re.escape(n)}\b", e["prompt"], re.I)] if m]
    return min(pos)[1] if pos else cfg["top"]


def _copia(origen: Path, destino: Path) -> None:
    """Copia el diseño sin el caché; los ficheros de datos grandes (> 256 kB) se enlazan, solo se leen."""
    destino.mkdir(parents=True, exist_ok=True)
    for f in origen.iterdir():
        if f.name == "__pycache__":
            continue
        if f.is_dir():
            _copia(f, destino / f.name)
        elif f.stat().st_size > 256_000:
            (destino / f.name).symlink_to(f.resolve())
        else:
            shutil.copy2(f, destino / f.name)


def prepara(e: dict, dir_k: Path, codigo: str | None, leng: str) -> tuple[Path, dict, str]:
    """Repositorio mínimo: herramientas (copia), hdl/<diseño> (copia) y los demás diseños y soluciones (enlaces).
    Devuelve la carpeta del diseño copiado, su fpga.yaml y el módulo objetivo."""
    import yaml
    if dir_k.exists():
        shutil.rmtree(dir_k)
    (dir_k / "herramientas").mkdir(parents=True)
    shutil.copy2(REPO / "herramientas" / "traza.py", dir_k / "herramientas")
    (dir_k / "evidencia" / "trazas").mkdir(parents=True)
    (dir_k / "soluciones").symlink_to(REPO / "soluciones")
    (dir_k / "hdl").mkdir()
    orig = REPO / e["banco"]
    for d in (REPO / "hdl").iterdir():
        if d.is_dir() and d.name != orig.name:
            (dir_k / "hdl" / d.name).symlink_to(d)
    copia = dir_k / "hdl" / orig.name
    _copia(orig, copia)
    cfg = yaml.safe_load((orig / "fpga.yaml").read_text(encoding="utf-8"))
    cfg.setdefault("vhdl", [])
    obj = objetivo(e, cfg, leng)
    if codigo is None:      # el diseño humano, para comparar volcados
        leng = "humano"
    gen = modulos(codigo) if leng in ("verilog", "vhdl") else {obj}
    quita = gen | {obj, obj.lower()}

    def define(f: str) -> bool:
        p = copia / f
        return p.is_file() and bool(modulos(p.read_text(encoding="utf-8", errors="replace")) & quita)

    if leng == "verilog":
        ext = ".sv" if any(f.endswith(".sv") and define(f) for f in cfg["verilog"]) else ".v"
        nombre = f"rtl/generado{ext}"
        cfg["verilog"] = [nombre] + [f for f in cfg["verilog"] if not define(f)]
        cfg["vhdl"] = []
        (copia / nombre).write_text(codigo, encoding="utf-8")
    elif leng == "vhdl":
        nombre = "rtl/generado.vhd"
        resto = [f for f in cfg["vhdl"] if not define(f)]
        cfg["vhdl"] = [f for f in resto if not f.startswith("tb/")] + [nombre] + [f for f in resto if f.startswith("tb/")]
        (copia / nombre).write_text(codigo, encoding="utf-8")
    elif leng == "amaranth":
        nombre = "generado_amaranth.py"
        (copia / nombre).write_text(codigo, encoding="utf-8")
        for f in cfg["verilog"]:
            if f.startswith("rtl/"):
                (copia / f).unlink(missing_ok=True)
        cfg["vhdl"] = []
    elif leng == "humano":
        cfg["vhdl"] = []
    else:   # hls: el Verilog de rtl/hls/ lo escribirá Vitis HLS
        nombre = "hls/fir.cpp"
        (copia / nombre).write_text(codigo, encoding="utf-8")
        shutil.rmtree(copia / "rtl" / "hls", ignore_errors=True)
        cfg["verilog"] = [f for f in cfg["verilog"] if not f.startswith("rtl/hls/")]
        cfg["vhdl"] = []
    cfg.pop("sin_vivado", None)
    # los ficheros de otros diseños, con su ruta real: yosys (WebAssembly) no sigue los enlaces de la copia
    for clave in ("verilog", "vhdl"):
        cfg[clave] = [os.path.realpath(copia / f) if f.startswith("../") else f for f in cfg[clave]]
    (copia / "fpga.yaml").write_text(yaml.safe_dump(cfg, allow_unicode=True, sort_keys=False), encoding="utf-8")
    return copia, cfg, obj


# ---------------------------------------------------------------- pasos previos: Amaranth y HLS
def amaranth(copia: Path, cfg: dict) -> tuple[bool, str]:
    destino = copia / cfg["verilog"][0]
    destino.parent.mkdir(exist_ok=True)
    p = _ejecuta([PY_FPGA, "-I", "generado_amaranth.py"], copia, 300)
    if p.memoria_agotada:
        return False, p.stderr[-MAX_ERRORES:]
    if p.returncode == 124:
        return False, "el programa no termina en 300 s"
    if not destino.exists():
        otros = [f for f in copia.rglob("*.v") if f.stat().st_mtime > time.time() - 400]
        if otros:
            shutil.move(otros[0], destino)
        elif "module " in p.stdout:
            destino.write_text(p.stdout[p.stdout.index("module "):].rsplit("endmodule", 1)[0] + "endmodule\n")
    if not destino.exists():
        return False, (p.stderr or p.stdout or "no se ha escrito el Verilog")[-MAX_ERRORES:]
    return True, p.stderr[-1000:]


def hls(copia: Path, cfg: dict, dir_c: Path) -> tuple[bool, str]:
    """csynth de Vitis HLS 2024.2 sobre el fir.cpp generado (como hls/sintetiza.py); copia el Verilog a rtl/hls/."""
    d = dir_c / "hls"
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    for f in (copia / "hls").iterdir():
        if f.suffix in (".h", ".cpp"):
            shutil.copy(f, d / f.name)
    tcl = ["open_project -reset prj", "set_top fir", "add_files fir.cpp", "open_solution -reset sol -flow_target vivado",
           "set_part xck26-sfvc784-2LV-c", "create_clock -period 3.333 -name ap_clk", "config_rtl -reset all",
           "csynth_design", "exit"]
    (d / "run.tcl").write_text("\n".join(tcl) + "\n")
    p = _ejecuta(["bash", "-c", "source /tools/Xilinx2/Vitis_HLS/2024.2/settings64.sh && vitis_hls -f run.tcl"], d, 1800)
    if p.memoria_agotada:
        return False, p.stderr[-MAX_ERRORES:]
    if p.returncode == 124:
        return False, "Vitis HLS no termina en 1800 s"
    vs = sorted((d / "prj" / "sol" / "syn" / "verilog").glob("*.v"))
    if not vs:
        errores = [l for l in p.stdout.splitlines() if re.search(r"ERROR|error:", l)]
        return False, "\n".join(errores[:30])[-MAX_ERRORES:] or "csynth falla"
    (copia / "rtl" / "hls").mkdir(parents=True, exist_ok=True)
    for v in vs:
        shutil.copy(v, copia / "rtl" / "hls" / v.name)
    cfg["verilog"] = [f"rtl/hls/{v.name}" for v in vs] + cfg["verilog"]
    import yaml
    (copia / "fpga.yaml").write_text(yaml.safe_dump(cfg, allow_unicode=True, sort_keys=False), encoding="utf-8")
    return True, ""


# ---------------------------------------------------------------- tope de memoria
# Todo lo que compila, sintetiza o simula código generado (iverilog, vvp, GHDL, cocotb, yosys, nextpnr, Amaranth,
# Vitis HLS) corre en un scope de systemd con MEMORIA_MAX y sin swap: un mutante del 26a-fir con un generate que no
# termina (k = k - 1) llevó ivl a 62 GB y colgó el equipo dos veces el 2026-12-21. El scope desaparece al terminar,
# así que el envoltorio lee memory.events de su propio cgroup y avisa si el núcleo mató algo por memoria.
MEMORIA_MAX = "8G"
MEMORIA_AGOTADA = f"memoria agotada ({MEMORIA_MAX})"   # aparece en stderr y en los errores del intento
_MARCA = "@@memoria-agotada@@"
_ENVOLTORIO = ('"$@"; rc=$?; f=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup)/memory.events; '
               f'grep -qs "^oom_kill [1-9]" "$f" && echo {_MARCA} >&2; exit $rc')
MAX_SALIDA = 4 << 20    # bytes que se guardan del final de la salida de cada orden: el resto no entra en memoria
_unidades = itertools.count()
_tope_comprobado = False


def _con_tope(orden: list[str]) -> tuple[str, list[str]]:
    unidad = f"ia-exp-{os.getpid()}-{next(_unidades)}"
    return unidad, ["systemd-run", "--user", "--scope", "--quiet", f"--unit={unidad}", "-p", f"MemoryMax={MEMORIA_MAX}",
                    "-p", "MemorySwapMax=0", "--", "sh", "-c", _ENVOLTORIO, "sh", *orden]


def comprueba_tope() -> None:
    """Sin tope no se ejecuta nada: lee memory.max y memory.swap.max desde dentro de un scope."""
    global _tope_comprobado
    if _tope_comprobado:
        return
    _, orden = _con_tope(["sh", "-c", "d=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); "
                                      "cat $d/memory.max $d/memory.swap.max"])
    p = subprocess.run(orden, capture_output=True, text=True, timeout=60)
    esperado = [str(int(MEMORIA_MAX[:-1]) << {"K": 10, "M": 20, "G": 30}[MEMORIA_MAX[-1]]), "0"]
    if p.returncode or p.stdout.split() != esperado:
        raise RuntimeError(f"el tope de memoria no se aplica (systemd-run --user): {p.stdout!r} {p.stderr!r}")
    _tope_comprobado = True


MIN_DISPONIBLE_GB = 20     # no se arranca nada con menos memoria disponible en el equipo: se espera


def espera_memoria() -> None:
    avisado = False
    while True:
        with open("/proc/meminfo") as f:
            d = next(int(l.split()[1]) for l in f if l.startswith("MemAvailable")) / 2**20
        if d >= MIN_DISPONIBLE_GB:
            return
        if not avisado:
            print(f"  esperando memoria: {d:.0f} GB disponibles, hacen falta {MIN_DISPONIBLE_GB}", flush=True)
            avisado = True
        time.sleep(30)


def _final(f) -> str:
    n = f.seek(0, os.SEEK_END)
    f.seek(max(0, n - MAX_SALIDA))
    texto = f.read().decode("utf-8", errors="replace")
    return (f"[… {(n - MAX_SALIDA) >> 20} MB de salida omitidos …]\n" if n > MAX_SALIDA else "") + texto


# ---------------------------------------------------------------- compilación, síntesis rápida y simulación
def _ejecuta(orden: list[str], cwd: Path, tiempo: int = 600) -> subprocess.CompletedProcess:
    """Ejecuta `orden` con tope de memoria (todo su árbol de procesos) y de tiempo. Tiempo agotado: returncode 124.
    Si el núcleo mata algo por memoria, `memoria_agotada` es True y stderr termina con MEMORIA_AGOTADA."""
    comprueba_tope()
    espera_memoria()
    entorno = dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}")
    unidad, envuelta = _con_tope([str(x) for x in orden])
    with tempfile.TemporaryFile() as out, tempfile.TemporaryFile() as err:
        try:
            rc = subprocess.run(envuelta, cwd=cwd, stdout=out, stderr=err, timeout=tiempo, env=entorno).returncode
        except subprocess.TimeoutExpired:
            rc = 124
        finally:    # los hijos (vvp bajo cocotb) no mueren con el envoltorio: se mata el scope entero
            subprocess.run(["systemctl", "--user", "kill", "--signal=KILL", f"{unidad}.scope"], capture_output=True)
        so, se = _final(out), _final(err)
    memoria = _MARCA in se or rc == -9
    if rc == 124 and not memoria:
        p = subprocess.CompletedProcess(orden, 124, "", f"tiempo agotado ({tiempo} s)")
    else:
        se = se.replace(_MARCA + "\n", "")
        if memoria:
            se += f"\n{MEMORIA_AGOTADA}: el sistema ha matado el proceso por superar {MEMORIA_MAX} de memoria\n"
        p = subprocess.CompletedProcess(orden, rc, so, se)
    p.memoria_agotada = memoria
    return p


def compila(copia: Path, cfg: dict, dir_c: Path) -> tuple[bool, str, str]:
    """Compila cada top de prueba con Icarus -Wall (o analiza con GHDL): éxito, errores y avisos de anchura."""
    dir_c.mkdir(parents=True, exist_ok=True)
    for f in list(copia.glob("rtl/*.hex")) + list(copia.glob("rtl/*.mem")) + list(copia.glob("rtl/*.vh")):
        shutil.copy(f, dir_c / f.name)
    tops = {cfg.get("top_prueba", {}).get(Path(p).stem, cfg["top"]) for p in cfg["pruebas"]}
    errores, avisos = [], []
    if cfg.get("vhdl"):
        fuentes = [str(copia / f) for f in cfg["vhdl"]]
        p = _ejecuta(["ghdl", "-a", "--std=08", f"--workdir={dir_c}", *fuentes], dir_c)
        if p.returncode == 0:
            for t in tops:
                p = _ejecuta(["ghdl", "-e", "--std=08", f"--workdir={dir_c}", t], dir_c)
                if p.returncode:
                    break
        if p.returncode:
            errores.append(p.stderr + p.stdout)
    fuentes = [str(copia / f) for f in cfg["verilog"]]
    for t in sorted(tops):
        p = _ejecuta(["iverilog", "-g2012", "-Wall", "-o", str(dir_c / "a.vvp"), "-s", t, *fuentes], dir_c)
        texto = p.stderr + p.stdout
        avisos += [l for l in texto.splitlines() if re.search(r"warning", l, re.I) and
                   re.search(r"width|bits|[Pp]adding|truncat|expects", l)]
        if p.returncode:
            errores.append(texto)
            break
    return not errores, "\n".join(errores), "\n".join(avisos)


def sintetizable(copia: Path, cfg: dict, dir_c: Path) -> tuple[bool, str]:
    lectura = "; ".join(f"read_verilog -sv {copia / f}" for f in cfg["verilog"])
    p = _ejecuta(["yowasp-yosys", "-q", "-p", lectura, "-p", f"hierarchy -check -top {cfg['top']}; proc"], dir_c, 600)
    texto = p.stderr + p.stdout
    if p.memoria_agotada:
        return False, MEMORIA_AGOTADA
    return p.returncode == 0, "\n".join(l for l in texto.splitlines() if "ERROR" in l or "rror" in l)[:MAX_ERRORES]


def simula(copia: Path, dir_c: Path, tiempo: int, sintesis: bool = False, vcd: bool = False) -> dict:
    """Ejecuta este mismo fichero con --simula en un proceso aparte (con tiempo máximo)."""
    orden = [PY_FPGA, str(Path(__file__).resolve()), "--simula", str(copia), str(dir_c)] + \
        (["--sintesis"] if sintesis else []) + (["--vcd"] if vcd else [])
    p = _ejecuta(orden, copia, tiempo)
    log = p.stdout + p.stderr
    m = re.findall(r"^RESULTADO (.*)$", p.stdout, re.M)
    r = json.loads(m[-1]) if m else {"simulacion": {}, "error": "el simulador no termina" if p.returncode == 124 else "falla"}
    if p.memoria_agotada:
        r["error"] = MEMORIA_AGOTADA
    r["log"] = log
    r["tiempo_agotado"] = p.returncode == 124 and not p.memoria_agotada
    r["memoria_agotada"] = p.memoria_agotada
    return r


def _con_volcado() -> None:
    """Hace que Icarus vuelque en VCD las señales del nivel superior (puertos_<prueba>.vcd) sin tocar banco.py."""
    import cocotb_tools.runner as R

    class IcarusVcd(R.Icarus):
        def build(self, *a, **kw):
            kw["waves"] = True
            return super().build(*a, **kw)

        def _create_iverilog_dump_file(self):
            self.iverilog_dump_file.write_text(
                "module cocotb_iverilog_dump();\ninitial begin\n"
                f'  $dumpfile("{self.build_dir}/puertos.vcd");\n  $dumpvars(1, {self.hdl_toplevel});\n'
                "end\nendmodule\n")

        def _test_command(self):
            cmds = super()._test_command()
            return [[("-vcd" if c in ("-none", "-fst") else c) for c in cmd] for cmd in cmds]

    original = R.get_runner
    R.get_runner = lambda nombre: IcarusVcd() if nombre == "icarus" else original(nombre)


def _simula_aqui(copia: Path, dir_c: Path, sintesis: bool, vcd: bool = False) -> None:
    sys.path.insert(0, str(REPO / "herramientas"))
    import banco
    if vcd:
        _con_volcado()
    banco.CONSTRUCCION = dir_c
    cfg = banco.cargar(copia)
    r = {}
    try:
        r["simulacion"] = banco.simular(copia, cfg)
    except BaseException as x:   # noqa: BLE001 - el simulador puede salir con SystemExit
        r["simulacion"], r["error"] = {}, f"{type(x).__name__}: {x}"
    if sintesis:
        try:
            r["ecp5"] = banco.sintetizar(copia, cfg, "ecp5")
        except BaseException as x:   # noqa: BLE001
            r["ecp5"] = {"error": [str(x)]}
    print("RESULTADO " + json.dumps(r, ensure_ascii=False), flush=True)


def pasa(sim: dict) -> bool:
    s = sim.get("simulacion", {})
    return bool(s) and all(v["fallan"] == 0 and v["pasan"] > 0 for v in s.values())


# ---------------------------------------------------------------- errores para el modelo y clasificación
def extracto_sim(log: str) -> str:
    lineas = log.splitlines()
    claves = re.compile(r"AssertionError|assert |Error|ERROR|FAIL|Exception|Traceback|timed out|Timeout|"
                        r"distint|discrepanc|latencia|!=", re.I)
    sel, vistas = [], set()
    for i, l in enumerate(lineas):
        if claves.search(l) and not re.search(r"results\.xml|Simulation failed|PASS=|INFO|running ", l):
            for x in lineas[i:i + 2]:
                x = re.sub(r"^\s*\d+\.\d+(ns|ps)\s+", "", x).rstrip()
                x = _rutas(x)
                if x and x not in vistas:
                    vistas.add(x)
                    sel.append(x)
    return "\n".join(sel)[-MAX_ERRORES:]


def _rutas(t: str) -> str:
    """Quita las rutas largas de los mensajes: el modelo solo necesita el nombre del fichero."""
    return re.sub(r"/[^\s:'\"]*/([\w.-]+\.(?:v|sv|vhd|vhdl|py|cpp|h|vh|hex))", r"\1", t)


# ---------------------------------------------------------------- comparación con el diseño humano (VCD)
def lee_vcd(ruta: Path, reloj: str = "clk") -> dict[str, tuple[int, list[str]]]:
    """{señal: (ancho, [valor en binario en cada flanco de bajada del reloj])} del ámbito superior."""
    ids, anchos, actual, muestras = {}, {}, {}, {}
    nivel, en_def = 0, True
    with open(ruta, encoding="utf-8", errors="replace") as f:
        for linea in f:
            linea = linea.strip()
            if not linea:
                continue
            if en_def:
                if linea.startswith("$scope"):
                    nivel += 1
                elif linea.startswith("$upscope"):
                    nivel -= 1
                elif linea.startswith("$var") and nivel == 1:
                    t = linea.split()
                    ids.setdefault(t[3], []).append(t[4])
                    anchos[t[4]] = int(t[2])
                elif linea.startswith("$enddefinitions"):
                    en_def = False
                    muestras = {n: [] for n in anchos}
                continue
            if linea[0] == "#":
                continue
            if linea[0] in "01xzXZ" and len(linea) > 1 and linea[1:] in ids and linea[0:1] != "b":
                val, cod = linea[0], linea[1:]
            elif linea[0] in "bB":
                val, cod = linea[1:].split()
            else:
                continue
            for n in ids.get(cod, []):
                if n == reloj and val == "0" and actual.get(reloj) == "1":
                    for m in muestras:      # flanco de bajada: los datos están quietos
                        muestras[m].append(actual.get(m, "x"))
                actual[n] = val.lower()
    return {n: (anchos[n], v) for n, v in muestras.items() if n != reloj}


def _norma(v: str, ancho: int) -> str:
    """El VCD abrevia los vectores: se extienden con ceros, o con X o Z si empiezan así."""
    return v if len(v) >= ancho else (v[0] if v[0] in "xz" else "0") * (ancho - len(v)) + v


def _entero(v: str, ancho: int, con_signo: bool = True) -> int | None:
    v = _norma(v, ancho)
    if any(c in "xz" for c in v):
        return None
    n = int(v, 2)
    return n - (1 << ancho) if con_signo and ancho > 1 and v.zfill(ancho)[0] == "1" and len(v) >= ancho else n


def compara_vcd(gen: dict, hum: dict, puertos: dict[str, str]) -> dict:
    """Primera divergencia de las salidas del diseño generado frente al humano, con el mismo banco, y qué parece.
    puertos: {nombre: "input" | "output"} del top de la prueba (de yosys, sobre el diseño humano)."""
    salidas = [n for n, d in puertos.items() if d == "output" and n in hum and n in gen and hum[n][0] == gen[n][0]]
    entradas = [n for n, d in puertos.items() if d == "input" and n in hum and hum[n][0] > 1]
    n = min([len(hum[c][1]) for c in salidas] + [len(gen[c][1]) for c in salidas] or [0])
    G = {c: [_norma(v, gen[c][0]) for v in gen[c][1][:n]] for c in salidas}
    H = {c: [_norma(v, hum[c][0]) for v in hum[c][1][:n]] for c in salidas}

    def igual(a, b):
        return a == b or "x" in b or "z" in b       # lo que el humano deja sin definir no se compara

    primero = {c: next((i for i in range(n) if not igual(G[c][i], H[c][i])), None) for c in salidas}
    primero = {c: i for c, i in primero.items() if i is not None}
    if not primero:
        return {"diverge": False}
    ciclo = min(primero.values())
    senales = sorted(c for c, i in primero.items() if i == ciclo)
    r = {"diverge": True, "ciclo": ciclo, "senales": senales}
    # 1) reset: la salida generada no está definida donde la humana sí
    if any("x" in G[c][ciclo] or "z" in G[c][ciclo] for c in senales):
        r["tipo"] = "reset"
        return r
    # 2) latencia: la secuencia generada es la humana desplazada d ciclos
    fin = min(n, ciclo + 64)
    for c in senales:
        base = sum(igual(G[c][i], H[c][i]) for i in range(ciclo, fin)) / max(1, fin - ciclo)
        for d in (1, -1, 2, -2, 3, -3, 4, -4):
            idx = [i for i in range(ciclo, fin) if 0 <= i - d < n]
            ok = sum(igual(G[c][i], H[c][i - d]) for i in idx)
            if len(idx) >= 4 and igual(G[c][ciclo], H[c][ciclo - d] if 0 <= ciclo - d < n else "?") \
                    and ok / len(idx) >= 0.9 and ok / len(idx) > base:
                r["tipo"], r["desfase"] = "latencia", d
                return r
    # 3) y 4) anchura y signo: ¿la primera diferencia llega justo con el primer valor grande o negativo de una entrada?
    E = {c: [_entero(v, hum[c][0]) for v in hum[c][1][:n]] for c in entradas}

    def primer_evento(pred):
        for i in range(n):
            if any(E[c][i] is not None and pred(c, i) for c in entradas):
                return i
        return None

    def activos_antes(t):
        return sum(1 for i in range(t) if any(E[c][i] for c in entradas))

    grande = primer_evento(lambda c, i: abs(E[c][i]) >= 1 << (hum[c][0] - 2))
    salto = primer_evento(lambda c, i: i > 0 and E[c][i - 1] is not None and
                          abs(E[c][i] - E[c][i - 1]) >= 1 << (hum[c][0] - 1))
    negativo = primer_evento(lambda c, i: E[c][i] < 0)
    for t in (grande, salto):
        if t is not None and t <= ciclo <= t + 8 and activos_antes(t) >= 8:
            r["tipo"], r["evento"] = "anchura", t
            return r
    if negativo is not None and negativo <= ciclo <= negativo + 8 and activos_antes(negativo) >= 8:
        r["tipo"], r["evento"] = "signo", negativo
        return r
    # 5) anchura por el patrón de bits: coinciden los bits bajos y fallan los altos
    pares = [(gen[c][0], _entero(G[c][i], gen[c][0]), _entero(H[c][i], gen[c][0]))
             for c in senales for i in range(ciclo, fin)]
    pares = [(w, g, h) for w, g, h in pares if g is not None and h is not None and g != h]
    if pares:
        r["lsb1"] = round(sum(abs(g - h) == 1 for _, g, h in pares) / len(pares), 3)

        def bajos_iguales(g, h, w):
            x = (g ^ h) & ((1 << w) - 1)
            return (x & -x).bit_length() - 1 if x else w
        if all(w > 2 for w, _, _ in pares) and \
                sum(bajos_iguales(g, h, w) >= (w + 1) // 2 for w, g, h in pares) >= 0.8 * len(pares):
            r["tipo"] = "anchura"
    return r


TIPOS = ["sintaxis", "no sintetizable", "reset", "latencia", "signo", "anchura", "otro",
         "memoria agotada al compilar", "memoria agotada al sintetizar", "memoria agotada al simular"]


def clasifica(e: dict, codigo: str, k: dict) -> str | None:
    """Regla automática, en este orden (la primera que se cumple):
    sintaxis: no compila o no elabora (Icarus, GHDL, Python de Amaranth o csynth de Vitis HLS);
    no sintetizable: compila pero yosys (hierarchy -check; proc) lo rechaza;
    después se comparan, flanco a flanco, las salidas del top en el volcado VCD con las del diseño humano bajo
    el mismo banco, desde el primer ciclo c en que difieren (compara_vcd):
      reset: la salida generada vale X o Z en c;
      latencia: desde c, la salida generada es la humana desplazada d = ±1…±4 ciclos (90 % de 64 ciclos);
      anchura: c llega en los 8 ciclos siguientes a la primera entrada por encima de 1/4 del fondo de escala, o al
               primer salto de más de media escala, tras al menos 8 ciclos con entradas activas;
      signo: igual, con la primera entrada negativa;
      anchura: en el 80 % de las diferencias coincide al menos la mitad baja de los bits (fallan los altos);
    si el volcado no decide (VHDL, tiempo agotado, ninguna divergencia), los mensajes del banco:
      reset: valores X o Z, o solo fallan las pruebas de reset o de arranque;
      latencia: el banco habla de latencia, intervalo o número de salidas, o se agota el tiempo;
      signo: el prompt pide datos con signo y el código no declara nada signed;
      anchura: Icarus avisa de anchuras distintas en una señal que difiere;
    otro: el resto (valores distintos sin más pista; lsb1 dice si difieren en ±1, un redondeo).
    Antes que todo: memoria agotada al compilar, al sintetizar o al simular, si el tope de memoria mató la herramienta."""
    if k["pasa"]:
        return None
    if k.get("memoria_agotada"):
        return f"memoria agotada al {k['memoria_agotada']}"
    if not k["compila"]:
        return "sintaxis"
    if not k.get("sintetizable", True):
        return "no sintetizable"
    v = k.get("vcd") or {}
    if v.get("tipo"):
        return v["tipo"]
    log = k.get("errores_sim", "")
    malas = re.findall(r"\.(\w+) failed", log)
    if re.search(r"Unresolvable|non-0/1|contains [xz]|'[xXzZ]'|\b[xz]{2,}\b", log) or \
            (malas and all(re.search(r"reset|arranque", m) for m in malas)):
        return "reset"
    if k.get("tiempo_agotado") or re.search(r"latenc|intervalo|salen \d+ muestras|salidas, el modelo|Timeout|"
                                            r"timed out|val mal|llega en", log, re.I):
        return "latencia"
    if re.search(r"con signo|signed", e["prompt"]) and not re.search(r"\bsigned\b|\$signed|signed\(", codigo):
        return "signo"
    sen = v.get("senales", [])
    if sen and any(re.search(rf"\b{re.escape(x)}\b", k.get("avisos_anchura", "")) for x in sen):
        return "anchura"
    return "otro"


def puertos(copia: Path, cfg: dict, top: str, dir_c: Path) -> dict[str, str]:
    """Dirección de cada puerto del top, leída por yosys."""
    js = dir_c / f"puertos-{top}.json"
    lectura = "; ".join(f"read_verilog -sv {copia / f}" for f in cfg["verilog"])
    _ejecuta(["yowasp-yosys", "-q", "-p", lectura, "-p", f"hierarchy -top {top}; proc; write_json {js}"], dir_c)
    try:
        m = json.loads(js.read_text())["modules"][top]["ports"]
    except Exception:   # noqa: BLE001
        return {}
    return {n: p["direction"] for n, p in m.items()}


def vcd_humano(e: dict, tiempo: int) -> tuple[Path, dict]:
    """Simula una vez el diseño del libro con volcado; guarda la construcción y los puertos de cada top en caché."""
    dir_c = CONSTR / "humano" / e["id"]
    hecho = dir_c / "hecho.json"
    if not hecho.exists():
        shutil.rmtree(dir_c, ignore_errors=True)
        copia, cfg, _ = prepara(e, dir_c / "repo", None, "verilog")
        sim = simula(copia, dir_c / "constr", tiempo, vcd=True)
        tops = {Path(p).stem: cfg.get("top_prueba", {}).get(Path(p).stem, cfg["top"]) for p in cfg["pruebas"]}
        hecho.write_text(json.dumps({"pasa": pasa(sim), "puertos": {m: puertos(copia, cfg, t, dir_c)
                                                                    for m, t in tops.items()}}))
    return dir_c / "constr" / (REPO / e["banco"]).name, json.loads(hecho.read_text())


def diagnostico(e: dict, cfg: dict, dir_c: Path, tiempo: int) -> dict:
    """compara_vcd() de la primera prueba en la que el generado se aparta del humano."""
    base_h, hecho = vcd_humano(e, tiempo)
    nombre = (REPO / e["banco"]).name
    for prueba in cfg["pruebas"]:
        mod = Path(prueba).stem
        fg, fh = dir_c / nombre / f"icarus-{mod}" / "puertos.vcd", base_h / f"icarus-{mod}" / "puertos.vcd"
        if fg.exists() and fh.exists():
            try:
                r = compara_vcd(lee_vcd(fg, cfg.get("reloj", "clk")), lee_vcd(fh, cfg.get("reloj", "clk")),
                                hecho["puertos"].get(mod, {}))
            except Exception as x:   # noqa: BLE001 - un VCD raro no para el experimento
                r = {"diverge": False, "error": str(x)[:200]}
            if r.get("diverge"):
                r["prueba"] = mod
                return r
    return {"diverge": False}


# ---------------------------------------------------------------- una ejecución (modelo, prompt, semilla)
def ejecuta(e: dict, modelo: str, semilla: int, tiempo_sim: int) -> dict:
    leng = lenguaje(e["prompt"])
    base = GENERADO / modelo / e["id"] / f"semilla-{semilla}"
    shutil.rmtree(base, ignore_errors=True)
    base.mkdir(parents=True)
    mensajes = [{"role": "system", "content": SISTEMA[leng]}, {"role": "user", "content": mensaje_inicial(e)}]
    reg = {"id": e["id"], "capitulo": e["capitulo"], "modelo": modelo, "modelo_ollama": MODELOS[modelo],
           "semilla": semilla, "opciones": OPCIONES, "lenguaje": leng, "adjuntos": [n for n, _ in adjuntos(e)],
           "intentos": [], "fin": False}
    for k in range(1, INTENTOS + 1):
        r = pide(modelo, mensajes, semilla)
        codigo = extrae(r["texto"], leng)
        dir_k = base / f"intento-{k}"
        dir_c = CONSTR / modelo / e["id"] / f"s{semilla}-k{k}"
        shutil.rmtree(dir_c, ignore_errors=True)
        copia, cfg, obj = prepara(e, dir_k, codigo, leng)
        t0 = time.time()
        it = {"intento": k, "segundos_generacion": r["segundos"], "tokens": r["tokens"],
              "tokens_prompt": r["tokens_prompt"], "lineas": codigo.count("\n") + 1, "objetivo": obj}
        ok, errores = True, ""
        if leng == "amaranth":
            ok, errores = amaranth(copia, cfg)
        elif leng == "hls":
            ok, errores = hls(copia, cfg, dir_c)
        avisos = ""
        if ok:
            ok, errores, avisos = compila(copia, cfg, dir_c / "compila")
        errores = _rutas(errores)
        it["compila"] = ok
        if not ok and MEMORIA_AGOTADA in errores:
            it["memoria_agotada"] = "compilar"
        it["avisos_anchura"] = avisos[:1500]
        sim = {}
        if ok:
            if leng != "vhdl":
                it["sintetizable"], err_y = sintetizable(copia, cfg, dir_c / "compila")
                if err_y == MEMORIA_AGOTADA:
                    it["memoria_agotada"] = "sintetizar"
            sim = simula(copia, dir_c, tiempo_sim, vcd=leng != "vhdl")
            it["simulacion"] = sim.get("simulacion", {})
            it["tiempo_agotado"] = sim["tiempo_agotado"]
            if sim["memoria_agotada"]:
                it["memoria_agotada"] = "simular"
            it["pasa"] = pasa(sim) and it.get("sintetizable", True)
            if not pasa(sim):
                errores = extracto_sim(sim["log"]) or sim.get("error", "el banco falla sin mensaje")
                if sim["memoria_agotada"] and MEMORIA_AGOTADA not in errores:
                    errores += "\n" + MEMORIA_AGOTADA + " al simular"
                if leng != "vhdl" and not sim["tiempo_agotado"] and not sim["memoria_agotada"]:
                    it["vcd"] = diagnostico(e, cfg, dir_c, tiempo_sim)
            elif not it.get("sintetizable", True):
                errores = "El banco pasa, pero yosys no lo sintetiza:\n" + err_y
            it["errores_sim"] = errores
            (dir_k / "sim.log").write_text(sim["log"][-6000:], encoding="utf-8")
        else:
            it["pasa"] = False
            it["errores_sim"] = errores[-MAX_ERRORES:]
        it["segundos_banco"] = round(time.time() - t0, 1)
        it["tipo_fallo"] = clasifica(e, codigo, it)
        (dir_k / "respuesta.txt").write_text(r["texto"], encoding="utf-8")
        if it["pasa"]:
            s = simula(copia, dir_c, tiempo_sim + 1800, sintesis=True)
            it["ecp5"] = {kk: s.get("ecp5", {}).get(kk) for kk in ("recursos", "fmax_mhz", "error")}
        (dir_k / "resultado.json").write_text(json.dumps(it, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        reg["intentos"].append(it)
        poda(dir_k, copia, leng)
        shutil.rmtree(dir_c, ignore_errors=True)
        print(f"  {modelo} {e['id']} s{semilla} intento {k}: {'PASA' if it['pasa'] else it['tipo_fallo']} "
              f"({r['segundos']} s + {it['segundos_banco']} s)", flush=True)
        if it["pasa"]:
            break
        mensajes += [{"role": "assistant", "content": r["texto"]},
                     {"role": "user", "content": "El diseño no pasa. Esto dicen el compilador y el simulador:\n```\n"
                      + (errores.strip() or "(sin mensaje)") + "\n```\nCorrige el código y devuélvelo completo en un "
                      "solo bloque."}]
    reg["fin"] = True
    (base / "registro.json").write_text(json.dumps(reg, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return reg


def poda(dir_k: Path, copia: Path, leng: str = "verilog") -> None:
    """Deja en intento-K solo lo que se generó, el fpga.yaml y los registros: el andamiaje se rehace con prepara()."""
    for f in copia.rglob("*"):
        if f.is_file() and (f.name.startswith("generado") or leng == "hls" and (f.name == "fir.cpp" or
                            f.parent.name == "hls" and f.parent.parent.name == "rtl") or f.suffix == ".v" and (copia / "generado_amaranth.py").exists()
                            and f.parent.name == "rtl"):
            destino = dir_k / f.relative_to(copia)
            destino.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(f, destino)
    shutil.copy2(copia / "fpga.yaml", dir_k / "fpga.yaml")
    for n in ("herramientas", "evidencia", "soluciones", "hdl"):
        p = dir_k / n
        if p.is_symlink():
            p.unlink()
        elif p.exists():
            shutil.rmtree(p)


# ---------------------------------------------------------------- resumen
def resumen() -> dict:
    regs = [json.loads(f.read_text(encoding="utf-8")) for f in sorted(GENERADO.glob("*/*/semilla-*/registro.json"))]
    regs = [r for r in regs if r.get("fin")]
    ejec = []
    for r in regs:
        its = r["intentos"]
        k_pasa = next((i["intento"] for i in its if i["pasa"]), None)
        ejec.append({"id": r["id"], "capitulo": r["capitulo"], "modelo": r["modelo"], "semilla": r["semilla"],
                     "lenguaje": r["lenguaje"], "intento_pasa": k_pasa, "n_intentos": len(its),
                     "compila_1": its[0]["compila"], "tipo_1": its[0]["tipo_fallo"],
                     "tipo_final": its[-1]["tipo_fallo"], "tipos": [i["tipo_fallo"] for i in its],
                     "seg_gen": [i["segundos_generacion"] for i in its], "seg_banco": [i["segundos_banco"] for i in its],
                     "tokens": [i["tokens"] for i in its], "lineas": [i["lineas"] for i in its],
                     "compila": [i["compila"] for i in its],
                     "pruebas": [[sum(v["pasan"] for v in i.get("simulacion", {}).values()),
                                  sum(v["pasan"] + v["fallan"] for v in i.get("simulacion", {}).values())]
                                 for i in its],
                     "primera_diferencia": [(i.get("vcd") or {}).get("ciclo") for i in its],
                     "ecp5": its[-1].get("ecp5") if k_pasa else None})
    humano = {}
    for p in prompts():
        ev = REPO / "evidencia" / f"{p['banco'].split('/')[-1]}.json"
        if ev.exists():
            s = json.loads(ev.read_text(encoding="utf-8")).get("sintesis", {}).get("ecp5", {})
            humano[p["id"]] = {"recursos": s.get("recursos"), "fmax_mhz": s.get("fmax_mhz")}
    res = {"descripcion": "Experimento del capítulo 17: diseños generados por modelos locales y juzgados por el banco",
           "orden": "~/.venvs/fpga/bin/python ia/experimento.py", "modelos": MODELOS, "opciones": OPCIONES,
           "semillas": SEMILLAS, "intentos_max": INTENTOS, "prompts": [p["id"] for p in prompts()],
           "fecha": time.strftime("%Y-%m-%d %H:%M"), "ejecuciones": ejec, "humano_ecp5": humano}
    (IA / "resultados.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    (REPO / "evidencia" / "17-ia-experimento.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n",
                                                               encoding="utf-8")
    return res


def reclasifica(ids: list[str] | None = None) -> None:
    """Vuelve a simular (sin el modelo) los intentos que compilan y fallan, con volcado, y rehace su tipo de fallo.
    Sirve para aplicar una regla nueva a lo ya generado sin repetir la generación."""
    por_id = {p["id"]: p for p in prompts()}
    for f in sorted(GENERADO.glob("*/*/semilla-*/registro.json")):
        reg = json.loads(f.read_text(encoding="utf-8"))
        e = por_id.get(reg["id"])
        if not e or (ids and reg["id"] not in ids) or not reg.get("fin"):
            continue
        leng, cambia = reg["lenguaje"], False
        for it in reg["intentos"]:
            if it["pasa"] or not it["compila"] or leng == "vhdl" or it.get("memoria_agotada"):
                continue
            dir_k = f.parent / f"intento-{it['intento']}"
            fuente = {"verilog": next(iter(sorted(dir_k.glob("rtl/generado.*"))), None),
                      "amaranth": dir_k / "generado_amaranth.py", "hls": dir_k / "hls" / "fir.cpp"}[leng]
            if not fuente or not fuente.exists():
                continue
            dir_t = CONSTR / "reclasifica" / reg["modelo"] / reg["id"] / f"s{reg['semilla']}-k{it['intento']}"
            shutil.rmtree(dir_t, ignore_errors=True)
            copia, cfg, _ = prepara(e, dir_t / "repo", fuente.read_text(encoding="utf-8"), leng)
            ok = True
            if leng == "amaranth":
                ok, _ = amaranth(copia, cfg)
            elif leng == "hls":
                ok, _ = hls(copia, cfg, dir_t / "c")
            if ok:
                ok = compila(copia, cfg, dir_t / "c" / "compila")[0]
            if not ok:
                continue
            ev = REPO / "evidencia" / f"{e['banco'].split('/')[-1]}.json"
            t = int(max(240, 8 * sum(v.get("segundos", 5) for v in json.loads(ev.read_text())["simulacion"].values())))
            sim = simula(copia, dir_t / "c", t, vcd=True)
            if pasa(sim):
                continue
            it["vcd"] = diagnostico(e, cfg, dir_t / "c", t)
            nuevo = clasifica(e, fuente.read_text(encoding="utf-8"), it)
            print(f"  {reg['modelo']} {reg['id']} s{reg['semilla']} intento {it['intento']}: "
                  f"{it['tipo_fallo']} -> {nuevo}", flush=True)
            it["tipo_fallo"], cambia = nuevo, True
            (dir_k / "resultado.json").write_text(json.dumps(it, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
            shutil.rmtree(dir_t, ignore_errors=True)
        if cambia:
            f.write_text(json.dumps(reg, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    resumen()


def main(argv: list[str]) -> int:
    if argv[:1] == ["--simula"]:
        _simula_aqui(Path(argv[1]), Path(argv[2]), "--sintesis" in argv, "--vcd" in argv)
        return 0
    if "--reclasifica" in argv:
        reclasifica(argv[argv.index("--ids") + 1].split(",") if "--ids" in argv else None)
        return 0
    if "--resumen" in argv:
        r = resumen()
        print(f"{len(r['ejecuciones'])} ejecuciones")
        return 0

    def opcion(nombre, defecto):
        return argv[argv.index(nombre) + 1].split(",") if nombre in argv else defecto
    modelos = opcion("--modelos", list(MODELOS))
    semillas = [int(s) for s in opcion("--semillas", [str(s) for s in SEMILLAS])]
    ids = opcion("--ids", None)
    lista = [p for p in prompts() if ids is None or p["id"] in ids]
    for s in semillas:
        for m in modelos:
            for e in lista:
                reg = GENERADO / m / e["id"] / f"semilla-{s}" / "registro.json"
                if reg.exists() and json.loads(reg.read_text(encoding="utf-8")).get("fin"):
                    continue
                ev = REPO / "evidencia" / f"{e['banco'].split('/')[-1]}.json"
                t_orig = sum(v.get("segundos", 5) for v in json.loads(ev.read_text())["simulacion"].values()) \
                    if ev.exists() else 60
                try:
                    ejecuta(e, m, s, int(max(240, 8 * t_orig)))
                except Exception as x:   # noqa: BLE001 - un fallo de una ejecución no para el experimento
                    print(f"  {m} {e['id']} s{s}: ERROR DEL EXPERIMENTO {type(x).__name__}: {x}", flush=True)
                resumen()
    resumen()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
