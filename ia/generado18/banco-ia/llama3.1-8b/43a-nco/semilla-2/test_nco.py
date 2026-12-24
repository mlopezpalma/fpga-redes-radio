import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer
import random
import numpy as np

def tabla_cuarto(P=12, A=16):
    """Un cuarto de onda con desplazamiento de media muestra: sen(π/2·(k+½)/2^(P-2))."""
    m = 1 << (P - 2)
    k = np.arange(m)
    return np.round((2 ** (A - 1) - 1) * np.sin(np.pi / 2 * (k + 0.5) / m)).astype(np.int64)

@cocotb.test()
def test_nco(dut):
    # Genera el reloj del puerto `clk`
    clk = Clock(dut.clk, 10, units="ns")  # Periodo de 10 ns
    cocotb.start_soon(clk.start())

    # Aplica el reset
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Estimulos dirigidos (casos límite):
    for x in range(-2**16, 2**16):  # -32768 a 32767
        dut.x.value = x
        await RisingEdge(dut.clk)

    # Estimulos aleatorios con semilla fija
    np.random.seed(0)
    for _ in range(100):
        x = random.randint(-2**16, 2**16 - 1)  # -32768 a 32767
        dut.x.value = x
        await RisingEdge(dut.clk)

    LATENCIA = 4

    # Compara cada salida con el modelo
    t = tabla_cuarto()
    m = len(t)
    fase = np.arange(1, 101) * fcw % (1 << N)
    def una(ps):
        cuad, idx = ps >> m, ps & ((1 << m) - 1)
        if cuad & 1:
            idx = (1 << m) - 1 - idx
        v = int(t[idx])
        return -v if cuad & 2 else v

    for i in range(LATENCIA, 101):
        ps = int(fase[i]) >> (N - P)
        s_exp = una(ps)
        s_obt = dut.y.value.integer
        assert s_exp == s_obt, f"Ciclo {i}, esperado: {s_exp}, obtenido: {s_obt}"

        c_exp = una((ps + (1 << m)) % (1 << P))
        c_obt = dut.sat.value.integer
        assert c_exp == c_obt, f"Ciclo {i}, esperado: {c_exp}, obtenido: {c_obt}"
