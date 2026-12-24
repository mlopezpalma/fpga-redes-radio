"""El mismo banco con una temporización diminuta y pulsos positivos (fpga.yaml,
parametros_prueba): comprueba que nada depende de los valores por defecto."""
import cocotb
from test_vga_timing import cuadro


@cocotb.test()
async def cuadro_pequeno(dut):
    await cuadro(dut)
