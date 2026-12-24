from cocotb import test
from cocotb.triggers import FallingEdge, RisingEdge, Timer
import random
import numpy as np

class NCOModel:
    def __init__(self, W, A):
        self.W = W
        self.A = A
        self.LIM = (1 << (A - 1)) - 1
        self.t = self.tabla_cuarto()

    def tabla_cuarto(self):
        m = 1 << (P - 2)
        k = np.arange(m)
        return np.round((2 ** (self.A - 1) - 1) * np.sin(np.pi / 2 * (k + 0.5) / m)).astype(np.int64)

    def nco(self, fcw, n_muestras):
        t = self.t
        m = P - 2
        fase = (np.arange(1, n_muestras + 1, dtype=object) * fcw) % (1 << N)
        def una(ps):
            cuad, idx = ps >> m, ps & ((1 << m) - 1)
            if cuad & 1:
                idx = (1 << m) - 1 - idx
            v = int(t[idx])
            return -v if cuad & 2 else v
        ps = [int(f) >> (N - P) for f in fase]
        s = np.array([una(p) for p in ps])
        c = np.array([una((p + (1 << m)) % (1 << P)) for p in ps])
        return s, c

async def test_nco(dut):
    model = NCOModel(W=16, A=20)
    clk = dut.clk
    rst = dut.rst
    x = dut.x
    y = dut.y
    sat = dut.sat
    resta = dut.resta

    # Reset
    await RisingEdge(clk)
    rst.value = 1
    await FallingEdge(clk)
    rst.value = 0

    # Casos límite
    for fcw in [2**16, -2**16]:
        s_exp, c_exp = model.nco(fcw, 10)
        for i in range(10):
            x.value = int(s_exp[i])
            await RisingEdge(clk)
            if y.value != s_exp[i] or sat.value != (s_exp[i] > model.LIM or s_exp[i] < -model.LIM):
                raise AssertionError(f"Ciclo {i}: valores esperados ({s_exp[i]}, {c_exp[i]}) vs obtenidos ({y.value}, {sat.value})")
            if resta.value == 1:
                assert y.value == c_exp[i]
            else:
                assert y.value != c_exp[i]

    # Estímulos aleatorios
    fcw = random.randint(-2**16, 2**16)
    s_exp, c_exp = model.nco(fcw, 1000)
    for i in range(1000):
        x.value = int(s_exp[i])
        await RisingEdge(clk)
        if y.value != s_exp[i] or sat.value != (s_exp[i] > model.LIM or s_exp[i] < -model.LIM):
            raise AssertionError(f"Ciclo {i}: valores esperados ({s_exp[i]}, {c_exp[i]}) vs obtenidos ({y.value}, {sat.value})")
        if resta.value == 1:
            assert y.value == c_exp[i]
        else:
            assert y.value != c_exp[i]

@cocotb.test()
def test_nco_test(dut):
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    await RisingEdge(dut.clk)
    test_nco(dut)

