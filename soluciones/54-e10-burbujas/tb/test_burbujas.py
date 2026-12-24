"""Banco de la solución 53.10: la salida burbujas frente al modelo de tiempos.

Para la red de 53a y latencias de 1 a 128, la clase, el logit y las burbujas coinciden con
modelo.red y modelo.ciclos; las burbujas son cero hasta L_LIM y no cero en L_LIM + 2.
"""
import cocotb

import modelo
import redes
from comun import MemoriaExterna, arranca, compara, configura


@cocotb.test()
async def burbujas(dut):
    X, _ = redes.mnist("test")
    capas = redes.red_53a()
    await arranca(dut)
    prog = modelo.compila(capas)
    mem = MemoriaExterna(dut)
    mem.programa(prog["memoria"])
    await configura(dut, prog)
    vistas = {}
    for L in (1, 16, modelo.L_LIM, modelo.L_LIM + 2, 64, 128):
        mem.programa(prog["memoria"], L, 1)
        (_, _, bu), = await compara(dut, capas, X[:1], mem)
        hw = int(dut.burbujas.value)
        assert hw == bu == modelo.ciclos(modelo.forma(capas), L)[1], f"L = {L}: {hw}, {bu}"
        vistas[L] = hw
    assert vistas[modelo.L_LIM] == 0 and vistas[modelo.L_LIM + 2] > 0
