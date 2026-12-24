"""La red que sale de sintetizar carrera.v: dos registros, y[n] = x[n-2]."""
import cocotb
from comun import comprueba


@cocotb.test()
async def red_sintetizada(dut):
    await comprueba(dut, "carrera_red", "07b-carrera-red")
