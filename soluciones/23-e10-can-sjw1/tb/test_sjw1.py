"""Ejercicio 22.10: el nodo CAN de 23b con SJW = 1. Barrido de Δ de −4 % a +4 % con la trama de 0xF0:
la tolerancia medida debe ser menor que con SJW = 2 y pasar en la cota de la condición II."""
import json
import os
import sys
from pathlib import Path

import cocotb

TB = Path(__file__).resolve().parents[3] / "hdl" / "23b-can" / "tb"
sys.path[:0] = [str(TB), str(TB.parent)]
import modelo as M  # noqa: E402
from test_can import Banco  # noqa: E402


@cocotb.test()
async def tolerancia_sjw1(dut):
    b = Banco(dut)
    filas = []
    for i in range(-16, 17):
        delta = i * 0.0025
        b.pon_reloj_b(delta)
        await b.reinicia()
        ok = True
        for nodo, otro in (("a", "b"), ("b", "a")):
            b.ev.clear()
            p = (0x0F0, 8, [0xF0] * 8)
            await b.pide(nodo, *p)
            await b.espera_libre(max_bits=400)
            ok = ok and b.recibidas(otro) == [p] and (nodo, "hecho") in b.ev \
                and not any(e[1] == "err" for e in b.ev)
        filas.append([round(delta, 4), ok])
    buenos = [d for d, ok in filas if ok]
    lim = min(max(buenos), -min(buenos))
    assert 0.0025 <= lim < 0.015, lim          # SJW = 2 pasaba hasta 1,5 %
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        ruta = Path(__file__).resolve().parents[3] / "evidencia" / "trazas" / "23-e10-can-sjw1.json"
        ruta.write_text(json.dumps({"SJW": 1, "filas": filas, "limite": lim}) + "\n", encoding="utf-8")
