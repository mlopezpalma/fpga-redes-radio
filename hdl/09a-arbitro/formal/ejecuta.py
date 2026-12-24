"""Verificación formal del árbitro y caza de mutantes.  Uso (desde repo/):
    ~/.venvs/fpga/bin/python hdl/09a-arbitro/formal/ejecuta.py

1. SymbiYosys con z3: BMC de 20 pasos, inducción con k = 3…6 y cobertura (arbitro.sby).
2. Cuatro mutantes del Verilog (MUTANTES): BMC de cada uno y caza con el banco cocotb en Icarus
   (pruebas aleatorias de T ciclos hasta el primer fallo, tb/caza.py).
Escribe evidencia/09a-formal.json y las trazas evidencia/trazas/09a-cover.json y 09a-m4-contraejemplo.json.
Trabaja en .construccion/09a-arbitro/formal: no toca la carpeta del diseño.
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
DISENO = AQUI.parent
REPO = DISENO.parents[1]
OBRA = REPO / ".construccion" / "09a-arbitro" / "formal"
BIN = Path(sys.executable).parent
SBY = [str(BIN / "yowasp-sby"), "--yosys", str(BIN / "yowasp-yosys"), "--smtbmc",
       str(BIN / "yowasp-yosys-smtbmc"), "--witness", str(BIN / "yowasp-yosys-witness")]
T_PRUEBA, MAX_PRUEBAS, SEMILLAS = 16, 100000, 5

# mutante: (qué texto del Verilog cambia, por qué), como haría una herramienta de mutación
MUTANTES = {
    "m1": [("ptr      <= (idx == N - 1) ? 0 : idx + 1;", "ptr      <= idx;")],
    "m2": [("      gnt <= 0;\n      if (hay)", "      if (hay) gnt <= 0;\n      if (hay)")],
    "m3": [("        hay = 1'b1;\n      end\n    end\n",
            "        hay = 1'b1;\n      end\n    end\n    if (&req && ptr == N - 1) idx = 0;\n")],
    "m4": [("  integer k, j;\n",
            "  integer k, j;\n  reg [2:0] racha;\n"
            "  always @(posedge clk)\n"
            "    if (rst) racha <= 0;\n"
            "    else racha <= (&req) ? ((racha == 7) ? 7 : racha + 1) : 0;\n"),
           ("ptr      <= (idx == N - 1) ? 0 : idx + 1;",
            "if (!(&req && racha >= 3)) ptr <= (idx == N - 1) ? 0 : idx + 1;")],
}


def sby(carpeta: Path, fichero: str, tarea: str) -> dict:
    t0 = time.time()
    p = subprocess.run([*SBY, "-f", fichero, tarea], cwd=carpeta, capture_output=True, text=True,
                       env=dict(os.environ, PATH=f"{BIN}:{os.environ['PATH']}"))
    log = p.stdout
    estado = re.findall(r"DONE \((\w+)", log)
    falla = re.findall(r"failed assertion \S+ at (\S+?)(?: step (\d+))?$", log, re.M)

    def linea(f):
        fich, resto = f.split(":")[:2]
        return (carpeta / fich).read_text(encoding="utf-8").splitlines()[int(resto.split(".")[0]) - 1].strip()
    cubiertos = [int(x) for x in re.findall(r"reached cover statement \S+ at \S+ step (\d+)", log)]
    return {"estado": estado[-1] if estado else "ERROR", "segundos": round(time.time() - t0, 2),
            "aserciones_falladas": [linea(f) for f, _ in falla],
            "paso_fallo": int(falla[0][1]) if falla and falla[0][1] else None,
            "pasos_cubiertos": cubiertos,
            "vcd": sorted(str(v.relative_to(carpeta)) for v in carpeta.glob(f"*_{tarea}/engine_0/*.vcd"))}


def prepara(carpeta: Path, verilog: str, profundidad_prueba: int = 5, n: int = 4) -> None:
    if carpeta.exists():
        shutil.rmtree(carpeta)
    carpeta.mkdir(parents=True)
    (carpeta / "arbitro.v").write_text(verilog, encoding="utf-8")
    shutil.copy(AQUI / "arbitro_formal.sv", carpeta)
    s = (AQUI / "arbitro.sby").read_text(encoding="utf-8").replace("../rtl/arbitro.v", "arbitro.v")
    s = re.sub(r"prove: depth \d+", f"prove: depth {profundidad_prueba}", s)
    s = s.replace("prep -top", f"chparam -set N {n} arbitro_formal\nprep -top")
    (carpeta / "arbitro.sby").write_text(s, encoding="utf-8")


def vcd_a_traza(vcd: Path, nombre: str, senales: dict) -> None:
    """Pasa una traza de SymbiYosys al formato de herramientas/traza.py (un valor por paso)."""
    ids, valores, paso = {}, {}, -1
    pila = []
    filas = []
    for lin in vcd.read_text().splitlines():
        p = lin.split()
        if lin.startswith("$scope"):
            pila.append(p[2])
        elif lin.startswith("$upscope"):
            pila.pop()
        elif lin.startswith("$var"):
            ids[p[3]] = ".".join(pila[1:] + [p[4]])
        elif lin.startswith("#"):
            if valores and int(lin[1:]) % 10 == 0:
                filas.append(dict(valores))
        elif lin.startswith("b") and len(p) == 2 and p[1] in ids:
            valores[ids[p[1]]] = int(p[0][1:], 2) if "x" not in p[0] else None
    filas.append(dict(valores))
    datos = {alias: [f.get(origen) for f in filas] for alias, origen in senales.items()}
    destino = REPO / "evidencia" / "trazas" / f"{nombre}.json"
    destino.write_text(json.dumps({"senales": list(senales), "con_signo": {s: False for s in senales},
                                   "anchos": {}, "datos": datos}, ensure_ascii=False) + "\n", encoding="utf-8")


def caza(verilog: Path, nombre: str, semilla: int) -> dict:
    """Ejecuta tb/caza.py con Icarus contra un Verilog dado."""
    from cocotb_tools.runner import get_runner
    dir_b = OBRA / "caza" / f"{nombre}-{semilla}"
    if dir_b.exists():
        shutil.rmtree(dir_b)
    dir_b.mkdir(parents=True)
    sys.path[:0] = [str(DISENO / "tb"), str(DISENO)]
    r = get_runner("icarus")
    r.build(sources=[verilog], hdl_toplevel="arbitro", build_dir=dir_b, timescale=("1ns", "1ps"), always=True)
    salida = dir_b / "caza.json"
    t0 = time.time()
    r.test(hdl_toplevel="arbitro", test_module="caza", build_dir=dir_b, test_dir=dir_b,
           extra_env={"CAZA_SEMILLA": str(semilla), "CAZA_T": str(T_PRUEBA), "CAZA_MAX": str(MAX_PRUEBAS),
                      "CAZA_SALIDA": str(salida)})
    del sys.path[:2]
    res = json.loads(salida.read_text())
    res["segundos"] = round(time.time() - t0, 1)
    return res


def main() -> int:
    original = (DISENO / "rtl" / "arbitro.v").read_text(encoding="utf-8")
    ev = {"fecha": time.time(), "t_prueba": T_PRUEBA, "max_pruebas": MAX_PRUEBAS, "original": {}, "mutantes": {}}
    # 1) el diseño correcto
    for k in (3, 4, 5, 6):
        c = OBRA / f"original-k{k}"
        prepara(c, original, k)
        ev["original"][f"prove_k{k}"] = sby(c, "arbitro.sby", "prove")
        print("original prove k =", k, ev["original"][f"prove_k{k}"]["estado"])
    # profundidad mínima de la inducción para N = 2…6 (la teoría dice k = N + 1)
    # con y sin la aserción interna ptr < N de rtl/arbitro.v
    sin_inv = re.sub(r"`ifdef FORMAL.*?`endif\n", "", original, flags=re.S)
    assert sin_inv != original
    for clave, texto in (("induccion", original), ("induccion_sin_invariante", sin_inv)):
        ev[clave] = {}
        for n in range(2, 7):
            for k in range(2, 9):
                c = OBRA / f"rejilla-n{n}-k{k}"
                prepara(c, texto, k, n)
                ev[clave][f"{n},{k}"] = sby(c, "arbitro.sby", "prove")["estado"]
                shutil.rmtree(c)
            print(clave, "N =", n, [ev[clave][f"{n},{k}"] for k in range(2, 9)])
    c = OBRA / "original"
    prepara(c, original)
    for tarea in ("bmc", "cover"):
        ev["original"][tarea] = sby(c, "arbitro.sby", tarea)
        print("original", tarea, ev["original"][tarea]["estado"])
    vcd_a_traza(c / ev["original"]["cover"]["vcd"][0], "09a-cover",
                {"rst": "rst", "req": "req_ant", "gnt": "gnt", "espera0": "espera<0>"})
    # 2) los mutantes
    for nombre, cambios in MUTANTES.items():
        v = original
        for viejo, nuevo in cambios:
            assert v.count(viejo) == 1, (nombre, viejo)
            v = v.replace(viejo, nuevo)
        c = OBRA / nombre
        prepara(c, v)
        r = {"bmc": sby(c, "arbitro.sby", "bmc")}
        r["caza"] = [caza(c / "arbitro.v", nombre, s) for s in range(1, SEMILLAS + 1)]
        ev["mutantes"][nombre] = r
        print(nombre, r["bmc"]["estado"], r["bmc"]["paso_fallo"], [x["pruebas"] for x in r["caza"]])
        if nombre == "m4" and r["bmc"]["vcd"]:
            vcd_a_traza(c / r["bmc"]["vcd"][0], "09a-m4-contraejemplo",
                        {"rst": "rst", "req": "req_ant", "gnt": "gnt", "ptr": "dut.ptr", "racha": "dut.racha"})
    (REPO / "evidencia" / "09a-formal.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n",
                                                         encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
