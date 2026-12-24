import cocotb
from cocotb.bus.semi_host import SemiHost
from cocotb.clock import Clock
from test_fifo_sincrona import FifoSincrona
import random

@cocotb.test()
async def test_fifo_sincrona(dut):
    # Generar reloj del puerto clk
    clock = Clock(dut.clk, 10, units="ns")  # Periodo de 10 ns
    await RisingEdge(dut.clk)

    # Aplicar reset
    dut.rst.value = 1
    for _ in range(5):  # Esperar al menos a que el reloj se active una vez
        await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Casos límite (vacío, lleno y medio)
    fifo = FifoSincrona(AW=16)

    # Vacío
    for _ in range(5):
        await RisingEdge(dut.clk)
    assert dut.y.value == 0, f"Error en ciclo {cocotb.SimTime():d}: esperado 0, obtenido {dut.y.value}"
    assert dut.sat.value == 0, f"Error en ciclo {cocotb.SimTime():d}: esperado 0, obtenido {dut.sat.value}"

    # Lleno
    fifo.pe = 2**16 - 1
    for _ in range(5):
        await RisingEdge(dut.clk)
    assert dut.y.value == 2**20 - 1, f"Error en ciclo {cocotb.SimTime():d}: esperado 0x{2**20-1:016x}, obtenido {dut.y.value}"
    assert dut.sat.value == 0, f"Error en ciclo {cocotb.SimTime():d}: esperado 0, obtenido {dut.sat.value}"

    # Medio
    fifo.pe = 2**15 + 1
    for _ in range(5):
        await RisingEdge(dut.clk)
    assert dut.y.value == (2**20 - 1) // 2, f"Error en ciclo {cocotb.SimTime():d}: esperado 0x{(2**20-1)//2:016x}, obtenido {dut.y.value}"
    assert dut.sat.value == 0, f"Error en ciclo {cocotb.SimTime():d}: esperado 0, obtenido {dut.sat.value}"

    # Estímulos aleatorios
    entradas = []
    for _ in range(100):
        esc = random.random() < 0.5
        din = random.randint(-2**15, 2**15)
        lee = random.random() < 0.5
        entradas.append((esc, din, lee))
    simu = simula(entradas, AW=16)

    # Comparar cada salida con el modelo
    for k in range(len(simu)):
        assert dut.y.value == simu[k][0], f"Error en ciclo {k}: esperado 0x{simu[k][0]:016x}, obtenido {dut.y.value}"
        assert dut.sat.value == simu[k][1], f"Error en ciclo {k}: esperado {simu[k][1]}, obtenido {dut.sat.value}"
