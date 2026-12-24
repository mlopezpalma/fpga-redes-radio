import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles
from random import getstate, randint, seed

W, K, G = 16, 4, 4
LATENCIA = 2


@cocotb.test()
async def test_media_exp(dut):
    # Generar el reloj
    clock = Clock(dut.clk, 10, units="ns")
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Semilla fija para reproducibilidad
    seed(42)

    # Casos límite
    cases = [
        ((0, 0), (0, 0)),
        ((1, -32768), (-32768, 0)),  # MIN·2^G
        ((1, 32767), (32767, 0)),    # MAX·2^G
        ((1, 32768), (32768, 0)),    # Redondeo al más cercano
        ((1, -32769), (-32768, 0)),  # Redondeo al más cercano
    ]

    for case in cases:
        dut.x.value = case[0][1]
        dut.x_val.value = case[0][0]
        await RisingEdge(dut.clk)
        assert int(dut.y) == case[1][0], f"Falló en caso límite {case[0]}, obtuvo {dut.y}, esperaba {case[1][0]}"
        assert dut.y_val.value.integer == case[1][1], f"Falló en caso límite {case[0]}, obtuvo {dut.y_val}, esperaba {case[1][1]}"

    # Casos aleatorios
    for _ in range(10):
        x = randint(-32768, 32767)
        dut.x.value = x
        dut.x_val.value = 1
        await RisingEdge(dut.clk)
        y_modelo = (x << G + (1 << (G - 1))) >> K >> G
        assert int(dut.y) == y_modelo, f"Falló en caso aleatorio {dut.x}, obtuvo {dut.y}, esperaba {y_modelo}"
        assert dut.y_val.value.integer == 0, "Falló en la validación de salida para el caso aleatorio"

    # Comparar con modelo.py
    for i in range(10):
        x = randint(-32768, 32767)
        entradas = [(1, x)] * (LATENCIA + 5)  # Latencia de 2 flancos más 3 ciclos extra para estabilización
        modelo_salida = media_exp(entradas)[LATENCIA:]
        dut.x.value = x
        dut.x_val.value = 1
        for _ in range(LATENCIA + 4):
            await RisingEdge(dut.clk)
        for ciclo, (y_modelo, y_val_modelo) in enumerate(modelo_salida):
            assert int(dut.y) == y_modelo, f"Falló en el ciclo {ciclo}, obtuvo {dut.y}, esperaba {y_modelo}"
            assert dut.y_val.value.integer == y_val_modelo, f"Falló en la validación de salida para el ciclo {ciclo}, obtuvo {dut.y_val}, esperaba {y_val_modelo}"

    print("Pruebas completas con éxito")
