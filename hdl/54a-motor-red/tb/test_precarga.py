"""Banco de 54a sin precarga: la FIFO de pesos cabe una sola ráfaga (AF = 4, 16 palabras = T).

Con Icarus, fpga.yaml construye el motor con AF = 4: el buscador solo pide la ráfaga siguiente
cuando la anterior se ha gastado entera, que es un búfer simple. Los ciclos de la red de 53a
frente a la latencia se comparan con el modelo de tiempos con fifo = 16 y quedan en
evidencia/54-ciclos.json («sin_precarga»). GHDL no recibe ese parámetro (el banco solo se lo pasa
a Icarus) y ejecuta las mismas pruebas con la FIFO por defecto, de 64 palabras.
"""
import json
from pathlib import Path

import cocotb
import numpy as np

import modelo
import redes
from comun import ICARUS, MemoriaExterna, arranca, compara, configura

EVI = Path(__file__).resolve().parents[3] / "evidencia"
FIFO = 16 if ICARUS else 1 << modelo.AF


@cocotb.test()
async def sin_precarga(dut):
    """La red de 53a con una FIFO de una ráfaga: diez imágenes bit a bit y los ciclos frente a L."""
    X, _ = redes.mnist("test")
    capas = redes.red_53a()
    await arranca(dut)
    prog = modelo.compila(capas)
    mem = MemoriaExterna(dut, 1, 1)
    mem.programa(prog["memoria"])
    await configura(dut, prog)
    await compara(dut, capas, X[:10], mem)
    filas = []
    for L in (1, 8, 16, 32, 64, 128):
        mem.programa(prog["memoria"], L, 1)
        (_, ci, bu), = await compara(dut, capas, X[:1], mem)
        esperado = modelo.ciclos(modelo.forma(capas), L, 1, fifo=FIFO)
        assert (ci, bu) == esperado, f"L = {L}: ({ci}, {bu}) y el modelo {esperado}"
        filas.append({"latencia": L, "cada": 1, "ciclos": ci, "burbujas": bu})
    if ICARUS:
        f = EVI / "54-ciclos.json"
        d = json.loads(f.read_text()) if f.exists() else {}
        d["sin_precarga"] = filas
        f.write_text(json.dumps(d, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
