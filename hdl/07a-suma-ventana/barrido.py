"""Barrido de la suma de ventana: recursos y frecuencia frente a N y a la arquitectura.

Usa las funciones de herramientas/banco.py: nextpnr en la ECP5 25K y Vivado en el K26.
Escribe evidencia/07a-barrido.json. Tarda unos 30 minutos (Vivado).
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/07a-suma-ventana/barrido.py [--sin-vivado]
"""
import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "herramientas"))
import banco  # noqa: E402

banco.CONSTRUCCION = REPO / ".construccion" / "barrido-07a"   # no pisa la del banco normal
DISENO = Path(__file__).resolve().parent
SALIDA = REPO / "evidencia" / "07a-barrido.json"


def main(argv):
    """Primero nextpnr en todos los puntos (minutos) y después Vivado (lento); lo hecho no se repite."""
    res = json.loads(SALIDA.read_text()) if SALIDA.exists() else {}
    pasos = [("ecp5", lambda d, c: banco.sintetizar(d, c, "ecp5"))]
    if "--sin-vivado" not in argv:
        pasos.append(("kria", banco.vivado))
    for fam, funcion in pasos:
        for N in (4, 8, 16, 32):
            for ARQ in (0, 1, 2):
                clave = f"N{N}-ARQ{ARQ}"
                r = res.setdefault(clave, {})
                if r.get(fam, {}).get("fmax_mhz") and "--repite" not in argv:
                    continue
                cfg = banco.cargar(DISENO)
                cfg["parametros"] = {"W": 12, "N": N, "ARQ": ARQ}
                cfg["frecuencia_mhz"] = 200
                cfg["vivado_mhz"] = 500
                r[fam] = funcion(DISENO, cfg)
                print(clave, fam, r[fam].get("recursos"), r[fam].get("fmax_mhz"), flush=True)
                SALIDA.write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main(sys.argv[1:])
