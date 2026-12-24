"""Formal de 18a-integrador con SymbiYosys (yosys y z3 de la cadena abierta): evidencia/18a-formal.json.

  1. prove (k-inducción) de P1-P3 en rtl/integrador.v;
  2. bmc de la variante rtl/integrador_fallo.v: profundidad del contraejemplo y sus valores;
  3. tiempo de bmc del diseño correcto frente a la profundidad.

Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/18a-integrador/formal/formal.py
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
BIN = Path(sys.executable).parent
TRABAJO = REPO / ".construccion" / "18a-integrador" / "formal"
SBY = [str(BIN / "yowasp-sby"), "--yosys", str(BIN / "yowasp-yosys"), "--smtbmc", str(BIN / "yowasp-yosys-smtbmc"),
       "--witness", str(BIN / "yowasp-yosys-witness")]


def sby(fichero: str, profundidad: int | None = None) -> dict:
    texto = (AQUI / fichero).read_text(encoding="utf-8")
    if profundidad:
        texto = re.sub(r"depth \d+", f"depth {profundidad}", texto)
    TRABAJO.mkdir(parents=True, exist_ok=True)
    nombre = Path(fichero).stem + (f"_{profundidad}" if profundidad else "")
    f = TRABAJO / f"{nombre}.sby"
    f.write_text(texto.replace("../rtl/", str(AQUI.parent / "rtl") + "/"), encoding="utf-8")
    shutil.rmtree(TRABAJO / nombre, ignore_errors=True)
    t0 = time.time()
    p = subprocess.run(SBY + ["-f", str(f)], cwd=TRABAJO, capture_output=True, text=True, timeout=3600,
                       env=dict(os.environ, PATH=f"{BIN}:{os.environ.get('PATH', '')}"))   # z3 está en el venv
    seg = round(time.time() - t0, 2)
    log = p.stdout
    r = {"resultado": "PASS" if "DONE (PASS" in log else "FAIL" if "DONE (FAIL" in log else "ERROR",
         "segundos": seg, "induccion": "successful proof by k-induction" in log}
    m = re.findall(r"Checking assertions in step (\d+)", log)
    r["ultimo_paso"] = int(m[-1]) if m else None
    m = re.search(r"Assert failed in \w+: (\S+)", log)
    if m:
        r["asercion"] = m.group(1).split("/")[-1]
        r["contraejemplo"] = lee_vcd(next((TRABAJO / nombre).rglob("trace.vcd")))
    return r


def lee_vcd(ruta: Path) -> list[dict]:
    """Valores de los puertos en cada paso del contraejemplo (con signo para x e y)."""
    ids, anchos, pasos, actual, t = {}, {}, [], {}, None
    for l in ruta.read_text().splitlines():
        m = re.match(r"\$var \w+ (\d+) (\S+) (\w+)(?: \[.*\])? \$end", l)
        if m and m.group(3) in ("clk", "rst", "x", "x_val", "resta", "y", "sat") and m.group(2) not in ids:
            ids[m.group(2)], anchos[m.group(3)] = m.group(3), int(m.group(1))
        elif l.startswith("#"):
            if t is not None:
                pasos.append(dict(actual))
            t = int(l[1:])
        elif l[:1] in "01" and l[1:] in ids:
            actual[ids[l[1:]]] = int(l[0])
        elif l.startswith("b"):
            v, i = l[1:].split()
            if i in ids:
                n, w = ids[i], anchos[ids[i]]
                x = int(v.replace("x", "0"), 2)
                actual[n] = x - (1 << w) if n in ("x", "y") and x >> (w - 1) else x
    pasos.append(dict(actual))
    # un paso por flanco de subida: nos quedamos con los instantes con clk = 1
    return [p for p in pasos if p.get("clk", 1) == 1] or pasos


def main() -> int:
    ev = {"prove": sby("integrador_prove.sby"), "fallo_bmc": sby("integrador_fallo_bmc.sby"), "barrido": []}
    for d in (5, 10, 20, 30, 40, 60, 80):
        ev["barrido"].append({"profundidad": d, **sby_bmc_correcto(d)})
    (REPO / "evidencia" / "18a-formal.json").write_text(json.dumps(ev, indent=1, ensure_ascii=False) + "\n",
                                                          encoding="utf-8")
    print(json.dumps({k: v for k, v in ev.items() if k != "barrido"}, ensure_ascii=False, indent=1))
    print("barrido:", [(b["profundidad"], b["segundos"], b["resultado"]) for b in ev["barrido"]])
    return 0


def sby_bmc_correcto(d: int) -> dict:
    """bmc del diseño correcto a profundidad d (escribe un .sby a partir del de la variante)."""
    texto = (AQUI / "integrador_fallo_bmc.sby").read_text(encoding="utf-8").replace("integrador_fallo", "integrador")
    (AQUI / "_integrador_bmc.sby").write_text(texto, encoding="utf-8")
    try:
        return sby("_integrador_bmc.sby", d)
    finally:
        (AQUI / "_integrador_bmc.sby").unlink()


if __name__ == "__main__":
    sys.exit(main())
