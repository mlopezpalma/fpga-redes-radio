"""Registro no bloqueante: y[n] = x[n-3], muestra a muestra con el modelo."""
import cocotb
from comun import comprueba


@cocotb.test()
async def no_bloqueante(dut):
    await comprueba(dut, "desplaza", "07b-desplaza")
