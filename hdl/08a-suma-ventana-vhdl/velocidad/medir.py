"""Velocidad de GHDL y de Icarus con el mismo diseño y un banco nativo (sin cocotb).

Compila suma_ventana (VHDL de 08a y SystemVerilog de 07a) con tb_nativo.vhd y tb_nativo.sv, lo ejecuta
para varios números de ciclos, comprueba que las dos sumas de comprobación coinciden y guarda los tiempos
en evidencia/08a-velocidad.json.  Uso (desde repo/): python hdl/08a-suma-ventana-vhdl/velocidad/medir.py
"""
import json
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[2]
CICLOS = [100, 1_000, 10_000, 100_000, 1_000_000]
REPETICIONES = 5


def crono(orden, cwd):
    mejor, salida = None, ""
    for _ in range(REPETICIONES):
        t0 = time.perf_counter()
        p = subprocess.run(orden, cwd=cwd, capture_output=True, text=True, check=True)
        t = time.perf_counter() - t0
        mejor = t if mejor is None else min(mejor, t)
        salida = p.stdout + p.stderr
    return mejor, re.search(r"chk=([0-9A-Fa-f]+)", salida).group(1).upper()


def main():
    rtl = AQUI.parent / "rtl"
    sv = REPO / "hdl" / "07a-suma-ventana" / "rtl" / "suma_ventana.sv"
    res = {"ciclos": CICLOS, "ghdl": [], "icarus": [], "chk_ghdl": [], "chk_icarus": []}
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        subprocess.run(["ghdl", "-a", "--std=08", rtl / "suma_ventana_pkg.vhd", rtl / "suma_ventana.vhd",
                        AQUI / "tb_nativo.vhd"], cwd=d, check=True)
        subprocess.run(["ghdl", "-e", "--std=08", "tb_nativo"], cwd=d, check=True)
        for n in CICLOS:
            t, c = crono(["ghdl", "-r", "--std=08", "tb_nativo", f"-gCICLOS={n}"], d)
            res["ghdl"].append(round(t, 4))
            res["chk_ghdl"].append(c)
            subprocess.run(["iverilog", "-g2012", "-P", f"tb_nativo.CICLOS={n}", "-o", f"sim{n}",
                            str(sv), str(AQUI / "tb_nativo.sv")], cwd=d, check=True)
            t, c = crono(["vvp", "-n", f"sim{n}"], d)
            res["icarus"].append(round(t, 4))
            res["chk_icarus"].append(c)
    assert res["chk_ghdl"] == res["chk_icarus"], (res["chk_ghdl"], res["chk_icarus"])
    res["herramientas"] = {"ghdl": subprocess.run(["ghdl", "--version"], capture_output=True, text=True)
                           .stdout.splitlines()[0],
                           "icarus": subprocess.run(["iverilog", "-V"], capture_output=True, text=True)
                           .stdout.splitlines()[0]}
    res["fecha"] = time.strftime("%Y-%m-%d")
    (REPO / "evidencia" / "08a-velocidad.json").write_text(json.dumps(res, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(res, indent=1))


if __name__ == "__main__":
    main()
