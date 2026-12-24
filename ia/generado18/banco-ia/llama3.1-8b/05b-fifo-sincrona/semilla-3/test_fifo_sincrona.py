import cocotb
from cocotb.triggers import RisingEdge
from cocotb.clock import Clock
from test_fifo_sincrona import FifoSincrona, simula, ocupaciones_aleatorias

@cocotb.test()
async def test_fifo_sincrona(dut):
    # Generar reloj del puerto clk y aplicar reset
    await RisingEdge(dut.clk)
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Casos límite: vacío, lleno, lectura y escritura
    casos_limite = [
        ([False, None, False], [None, 0, True, True, 0]),  # Vacío
        ([True, 1, False], [None, 1, True, True, 2]),     # Lleno
        ([True, -1, True], [-1, 1, True, False, 2]),      # Lectura y escritura
    ]
    for caso in casos_limite:
        await dut.clk.posedge()
        assert caso[0] == simula(caso[0])[0][:-3]  # Comparar salidas

    # Estímulos aleatorios con semilla fija
    ciclos = 100
    AW, semilla = 16, 5
    entradas_aleatorias = ocupaciones_aleatorias(1/2, 1/2, ciclos, AW, semilla)
    salida_modelo = simula(entradas_aleatorias, AW)[ciclos-1]
    salida_obtenida = []
    for k in range(ciclos):
        await RisingEdge(dut.clk)
        e, l = entradas_aleatorias[k]
        salida_obtenida.append((dut.y.value.integer if l else None,
                                dut.sat.value.integer,
                                dut.llena.value.integer,
                                dut.vacia.value.integer,
                                dut.ocupacion.value.integer))
    for k in range(ciclos):
        assert salida_modelo == salida_obtenida[k], f"Ciclo {k}: Salida esperada = {salida_modelo}, Salida obtenida = {salida_obtenida[k]}"
