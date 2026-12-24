"""Barrido de 10a: recursos y frecuencia frente a N y a la red.

Genera con Amaranth cada variante (W = 8) en .construccion/barrido-10a/, la pasa
por yosys y nextpnr en la ECP5 25K y por Vivado en el K26 (funciones de banco.py)
y cuenta las líneas del Verilog que escriben Amaranth y MyHDL.
Escribe evidencia/10a-barrido.json.  Uso (desde repo/):
~/.venvs/fpga/bin/python hdl/10a-ordenacion/barrido.py [--sin-vivado]
"""
import json
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REPO = AQUI.parents[1]
sys.path[:0] = [str(REPO / "herramientas"), str(AQUI)]
import banco  # noqa: E402
import generador  # noqa: E402

banco.CONSTRUCCION = REPO / ".construccion" / "barrido-10a"
SALIDA = REPO / "evidencia" / "10a-barrido.json"
REDES = ("transposicion", "bitonica", "par_impar")


def lineas(f):
    return sum(1 for l in Path(f).read_text().splitlines() if l.strip())


def main(argv):
    res = json.loads(SALIDA.read_text()) if SALIDA.exists() else {}
    pasos = [("ecp5", lambda d, c: banco.sintetizar(d, c, "ecp5"))]
    if "--sin-vivado" not in argv:
        pasos.append(("kria", banco.vivado))
    for fam, funcion in pasos:
        for red in REDES:
            for n in (4, 8, 16, 32):
                clave = f"{red}-N{n}"
                r = res.setdefault(clave, {})
                d = banco.CONSTRUCCION / "fuentes" / clave
                d.mkdir(parents=True, exist_ok=True)
                generador.genera(n, 8, red, d / "ordenacion.v")
                r["lineas_amaranth"] = lineas(d / "ordenacion.v")
                if fam in r and "--repite" not in argv:
                    continue
                cfg = {"top": "ordenacion", "reloj": "clk", "vhdl": [],
                       "verilog": ["ordenacion.v"], "parametros": {},
                       "pruebas": [], "frecuencia_mhz": 200, "vivado_mhz": 500}
                r[fam] = funcion(d, cfg)
                print(clave, fam, r[fam].get("recursos"), r[fam].get("fmax_mhz"),
                      flush=True)
                SALIDA.write_text(json.dumps(res, indent=1, ensure_ascii=False)
                                  + "\n", encoding="utf-8")
    # líneas del Verilog de MyHDL (par_impar) frente a N
    import importlib.util
    ruta = REPO / "hdl" / "10b-ordenacion-myhdl" / "generador.py"
    spec = importlib.util.spec_from_file_location("gen_myhdl", ruta)
    g_myhdl = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(g_myhdl)
    for n in (4, 8, 16, 32):
        d = banco.CONSTRUCCION / "fuentes" / f"myhdl-N{n}"
        d.mkdir(parents=True, exist_ok=True)
        g_myhdl.genera(n, 8, "par_impar", d)
        res[f"par_impar-N{n}"]["lineas_myhdl"] = lineas(d / "ordenacion.v")
        res[f"par_impar-N{n}"]["lineas_myhdl_vhdl"] = lineas(d / "ordenacion.vhd")
    SALIDA.write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n",
                      encoding="utf-8")


if __name__ == "__main__":
    main(sys.argv[1:])
