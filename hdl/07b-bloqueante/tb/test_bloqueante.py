"""Registro bloqueante en un solo bloque: se queda en un retardo de un ciclo."""
import cocotb
from comun import comprueba


@cocotb.test()
async def bloqueante(dut):
    await comprueba(dut, "desplaza_bloq", "07b-desplaza-bloq")
