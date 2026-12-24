"""¿Detecta el banco un controlador que se salta un tiempo? Compila sdram_ctrl.v con un tiempo un ciclo más
corto que la hoja de datos y pasa las pruebas «dirigida» y «aleatoria»; anota qué prueba falla y con qué
mensaje del modelo. Escribe evidencia/24-mutantes.json.

Uso (desde repo/, con tope de memoria):
  systemd-run --user --scope --quiet -p MemoryMax=8G -p MemorySwapMax=0 -- \
      ~/.venvs/fpga/bin/python hdl/24a-sdram/mutantes.py
"""
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

D = Path(__file__).resolve().parent
REPO = D.parents[1]
sys.path.insert(0, str(D))
import modelo  # noqa: E402

P = modelo.PARAMETROS_100
MUTANTES = {"TRCD": P["tRCD"] - 1, "TRP": P["tRP"] - 1, "TRAS": P["tRAS"] - 1, "TRFC": P["tRFC"] - 1,
            "TWR": P["tWR"] - 1, "CL": P["CL"] + 1}
PRUEBAS = ["dirigida", "aleatoria"]

CODIGO = """
import sys
from cocotb_tools.runner import get_runner
D, b, nombre, valor, prueba = sys.argv[1:]
sys.path[:0] = [D + "/tb", D]
r = get_runner("icarus")
r.build(sources=[D + "/rtl/sdram_ctrl.v"], hdl_toplevel="sdram_ctrl", build_dir=b,
        timescale=("1ns", "1ps"), parameters={nombre: int(valor)}, always=True)
r.test(hdl_toplevel="sdram_ctrl", test_module="test_sdram", build_dir=b, test_dir=b,
       testcase=[prueba], extra_env={"BANCO_SIM": "mutante"})
"""


def corre(nombre, valor, prueba):
    b = REPO / ".construccion" / "24a-sdram-mutantes" / f"{nombre}-{prueba}"
    if b.exists():
        shutil.rmtree(b)
    b.mkdir(parents=True)
    p = subprocess.run([sys.executable, "-c", CODIGO, str(D), str(b), nombre, str(valor), prueba],
                       capture_output=True, text=True, timeout=900,
                       env={**os.environ, "BANCO_SIM": "mutante"})
    salida = p.stdout + p.stderr
    paso = re.search(r"PASS=(\d+) FAIL=(\d+)", salida)
    msg = re.findall(r"AssertionError: (.+)", salida)
    return {"falla": bool(paso and int(paso.group(2))), "mensaje": msg[-1].strip() if msg else None}


def main():
    res = {}
    for nombre, valor in MUTANTES.items():
        res[nombre] = {"valor": valor, "correcto": P["CL"] if nombre == "CL" else P["t" + nombre[1:]]}
        for prueba in PRUEBAS:
            res[nombre][prueba] = corre(nombre, valor, prueba)
            print(nombre, valor, prueba, res[nombre][prueba], flush=True)
    (REPO / "evidencia" / "24-mutantes.json").write_text(json.dumps(res, ensure_ascii=False, indent=1) + "\n",
                                                         encoding="utf-8")


if __name__ == "__main__":
    main()
