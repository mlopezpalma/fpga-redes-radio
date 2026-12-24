"""La carrera en simulación: mide qué retardo da este simulador, ciclo a ciclo.

No hay una respuesta correcta: la norma deja libre el orden de los dos bloques.
La prueba exige que cada salida sea x[n-1] o x[n-2], cuenta cuántas de cada y lo
guarda en evidencia/trazas/07b-carrera-retardo.json.
"""
import json
import os
from pathlib import Path

import cocotb
from comun import mide


@cocotb.test()
async def carrera_rtl(dut):
    xs, ys = await mide(dut, traza="07b-carrera")
    y = [0] + ys[:-1]          # y[n] alineada con x[n], como en comun.comprueba
    uno = dos = 0
    for n in range(8, len(xs)):
        if xs[n - 1] == xs[n - 2]:
            continue           # no distingue
        assert y[n] in (xs[n - 1], xs[n - 2]), f"ciclo {n}: {y[n]}"
        uno += y[n] == xs[n - 1]
        dos += y[n] == xs[n - 2]
    sim = os.environ.get("BANCO_SIM", "icarus")
    destino = Path(__file__).resolve().parents[3] / "evidencia" / "trazas" / "07b-carrera-retardo.json"
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_text(json.dumps({"simulador": sim, "ciclos_retardo_1": uno,
                                   "ciclos_retardo_2": dos}) + "\n", encoding="utf-8")
    dut._log.info("carrera.v en %s: %d ciclos con retardo 1 y %d con 2", sim, uno, dos)
