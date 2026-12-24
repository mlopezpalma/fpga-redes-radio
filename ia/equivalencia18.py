"""Mutantes que sobreviven al banco (capítulo 18): ¿son equivalentes al diseño del libro o son huecos del banco?

Para cada mutante vivo de evidencia/18-ia-experimento.json, SymbiYosys (yosys y z3) monta un «miter» con el original
(gold) y el mutante (gate), mismas entradas y biestables a cero al arrancar, y afirma que cada salida es igual en cada
ciclo. Modo prove: el caso base es un bmc de PROFUNDIDAD ciclos y después se intenta la k-inducción.
  - PASS: equivalente, demostrado para cualquier número de ciclos;
  - FAIL: difiere; el contraejemplo da el primer ciclo con una salida distinta (un hueco del banco);
  - UNKNOWN: iguales en PROFUNDIDAD ciclos, pero la inducción no cierra;
  - tiempo agotado (TIEMPO_S): iguales en los ciclos que z3 llegó a comprobar («ciclos_iguales»).
Las memorias (tablas $readmemh) se convierten en lógica con `memory` antes del miter. Cada sby corre con el tope de memoria de ia/experimento.py. Escribe evidencia/18-equivalencia.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python ia/equivalencia18.py
"""
import json
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import experimento as X  # noqa: E402
import yaml  # noqa: E402

REPO = X.REPO
TRABAJO = REPO / ".construccion" / "ia18" / "equivalencia"
SALIDA = REPO / "evidencia" / "18-equivalencia.json"
PROFUNDIDAD = 40
TIEMPO_S = 300
SBY = ["yowasp-sby", "-f", "--yosys", "yowasp-yosys", "--smtbmc", "yowasp-yosys-smtbmc",
       "--witness", "yowasp-yosys-witness"]


def sby(top: str, rtl: list[str]) -> str:
    return f"""[options]
mode prove
depth {PROFUNDIDAD}

[engines]
smtbmc z3

[script]
read_verilog -sv gold.v
rename {top} gold
read_verilog -sv gate.v
rename {top} gate
proc
memory
setundef -undriven -init -zero
miter -equiv -flatten -make_assert gold gate miter
hierarchy -top miter
flatten

[files]
{chr(10).join(rtl)}
"""


def comprueba(diseno: str, n: int) -> dict:
    d = REPO / "hdl" / diseno
    cfg = yaml.safe_load((d / "fpga.yaml").read_text(encoding="utf-8"))
    fuente = [x for x in cfg["verilog"] if x.startswith("rtl/")][0]
    w = TRABAJO / diseno / f"m{n:02d}"
    shutil.rmtree(w, ignore_errors=True)
    w.mkdir(parents=True)
    shutil.copy(d / fuente, w / "gold.v")
    shutil.copy(REPO / "ia" / "generado18" / "mutantes" / diseno / f"m{n:02d}.v", w / "gate.v")
    extras = [f.name for f in (d / "rtl").iterdir() if f.suffix in (".hex", ".mem")]
    for f in extras:
        shutil.copy(d / "rtl" / f, w / f)
    (w / "eq.sby").write_text(sby(cfg["top"], ["gold.v", "gate.v"] + extras), encoding="utf-8")
    p = X._ejecuta(SBY + ["eq.sby"], w, TIEMPO_S)
    log = p.stdout + p.stderr
    if getattr(p, "memoria_agotada", False):
        return {"resultado": "memoria agotada"}
    if p.returncode == 124:
        pasos = re.findall(r"basecase: .*Checking assertions in step (\d+)", (w / "eq" / "logfile.txt").read_text(
            encoding="utf-8", errors="replace") if (w / "eq" / "logfile.txt").exists() else "")
        return {"resultado": "tiempo agotado", "ciclos_iguales": int(pasos[-1]) if pasos else 0}
    m = re.search(r"DONE \((PASS|FAIL|UNKNOWN|ERROR)", log)
    r = {"resultado": m.group(1) if m else "ERROR"}
    paso = re.search(r"failed assertion .* at\s+step (\d+)", log)
    if paso:
        r["ciclo"] = int(paso.group(1))
    seg = re.search(r"Elapsed clock time \[H:MM:SS \(secs\)\]: [\d:]+ \((\d+)\)", log)
    if seg:
        r["segundos"] = int(seg.group(1))
    if r["resultado"] == "ERROR":
        r["log"] = log[-800:]
    return r


def main() -> int:
    exp = json.loads((REPO / "evidencia" / "18-ia-experimento.json").read_text(encoding="utf-8"))
    previo = json.loads(SALIDA.read_text(encoding="utf-8")) if SALIDA.exists() else {}
    for dm in exp["mutantes"]:
        diseno = dm["diseno"]
        for mu in dm["mutantes"]:
            clave = f"{diseno}/m{mu['n']:02d}"
            if not (mu.get("compila") and mu.get("pasa")) or clave in previo:
                continue
            r = comprueba(diseno, mu["n"]) | {k: mu[k] for k in ("tipo", "linea", "antes", "despues")}
            previo[clave] = r
            print(f"  {clave} l.{mu['linea']} {mu['antes']!r}→{mu['despues']!r}: {r['resultado']}"
                  + (f" (ciclo {r['ciclo']})" if "ciclo" in r else ""), flush=True)
            SALIDA.write_text(json.dumps(previo, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    shutil.rmtree(TRABAJO, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
