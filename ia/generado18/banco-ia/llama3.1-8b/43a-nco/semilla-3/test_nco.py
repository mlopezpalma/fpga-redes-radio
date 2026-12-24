import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge
import random
import numpy as np

def tabla_cuarto(P=12, A=16):
    """Un cuarto de onda con desplazamiento de media muestra: sen(π/2·(k+½)/2^(P-2))."""
    m = 1 << (P - 2)
    k = np.arange(m)
    return np.round((2 ** (A - 1) - 1) * np.sin(np.pi / 2 * (k + 0.5) / m)).astype(np.int64)

@cocotb.test()
async def test_nco(dut):
    # Genera el reloj del puerto clk
    clk = Clock(dut.clk, 10, units="ns")
    cocotb.start_soon(clk.start())

    # Aplica el reset
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Manda estímulos dirigidos (casos límite)
    fcw = np.array([2**10, -2**10, 0])
    x = np.array([-2**(16-1), 2**(16-1) + 1, 0])

    for i in range(len(fcw)):
        dut.x.value = int(x[i])
        await RisingEdge(dut.clk)
        s_modelo, c_modelo = tabla_cuarto(P=12, A=16)[fcw[i] % (1 << 32)]
        s_dut, c_dut, y_dut, sat_dut = dut.s.value, dut.c.value, dut.y.value, dut.sat.value
        for j in range(32):
            if s_dut != s_modelo[j]:
                assert False, f"Ciclo {i}:\nEsperado: {s_modelo[j]:0>16b}\nObtenido: {s_dut[j]:0>16b}"
            if c_dut != c_modelo[j]:
                assert False, f"Ciclo {i}:\nEsperado: {c_modelo[j]:0>16b}\nObtenido: {c_dut[j]:0>16b}"

    # Manda estímulos aleatorios con semilla fija
    random.seed(42)
    fcw = np.array([random.randint(-2**10, 2**10) for _ in range(100)])
    x = np.array([random.randint(-2**(16-1), 2**(16-1)) for _ in range(100)])

    for i in range(len(fcw)):
        dut.x.value = int(x[i])
        await RisingEdge(dut.clk)
        s_modelo, c_modelo = tabla_cuarto(P=12, A=16)[fcw[i] % (1 << 32)]
        s_dut, c_dut, y_dut, sat_dut = dut.s.value, dut.c.value, dut.y.value, dut.sat.value
        for j in range(32):
            if s_dut != s_modelo[j]:
                assert False, f"Ciclo {i}:\nEsperado: {s_modelo[j]:0>16b}\nObtenido: {s_dut[j]:0>16b}"
            if c_dut != c_modelo[j]:
                assert False, f"Ciclo {i}:\nEsperado: {c_modelo[j]:0>16b}\nObtenido: {c_dut[j]:0>16b}"

    # Compara cada salida con el modelo, bit a bit y ciclo a ciclo según la latencia de la especificación
    LATENCIA = 4
    fcw = np.array([random.randint(-2**10, 2**10) for _ in range(100)])
    x = np.array([random.randint(-2**(16-1), 2**(16-1)) for _ in range(100)])

    for i in range(len(fcw)):
        dut.x.value = int(x[i])
        await RisingEdge(dut.clk)
        s_modelo, c_modelo = tabla_cuarto(P=12, A=16)[fcw[i] % (1 << 32)]
        s_dut, c_dut, y_dut, sat_dut = dut.s.value, dut.c.value, dut.y.value, dut.sat.value

        for j in range(LATENCIA):
            for k in range(32):
                if s_dut[j] != s_modelo[k]:
                    assert False, f"Ciclo {i}, latencia {j}:\nEsperado: {s_modelo[k]:0>16b}\nObtenido: {s_dut[j]:0>16b}"
                if c_dut[j] != c_modelo[k]:
                    assert False, f"Ciclo {i}, latencia {j}:\nEsperado: {c_modelo[k]:0>16b}\nObtenido: {c_dut[j]:0>16b}"

        for j in range(32):
            if y_dut != s_modelo[j]:
                assert False, f"Ciclo {i}, latencia 4:\nEsperado: {s_modelo[j]:0>16b}\nObtenido: {y_dut[j]:0>16b}"
            if sat_dut != (s_modelo[j] < -2**(A-1) or s_modelo[j] > 2**(A-1)):
                assert False, f"Ciclo {i}, latencia 4:\nEsperado: {int(sat_dut):0>16b}\nObtenido: {(s_modelo[j] < -2**(A-1) or s_modelo[j] > 2**(A-1))}"
