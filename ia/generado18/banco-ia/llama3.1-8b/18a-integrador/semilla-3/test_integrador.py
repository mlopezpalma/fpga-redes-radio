import cocotb
from cocotb.triggers import RisingEdge, FallingEdge
from cocotb.result import TestFailure
from random import randint

def integrador_modelo(entradas):
    """Modelo de referencia de 18a-integrador: integrador con suma o resta y saturación simétrica, en enteros.

    Es la especificación del capítulo 18 (y el prompt del banco que escribe la IA). En cada flanco con x_val:
        s   = y + x        (resta = 0)     o     s = y - x     (resta = 1)
        y  <- min(max(s, -LIM), LIM),  LIM = 2^(A-1) - 1
        sat <- 1 si s estaba fuera de [-LIM, LIM], si no 0
    Sin x_val, y y sat no cambian. Latencia 1: y es el propio acumulador.
    rst (síncrono) pone y = 0 y sat = 0. x tiene W bits con signo: -x de x = -2^(W-1) es 2^(W-1),
    que no cabe en W bits.
    """
    W, A = 16, 20
    LIM = (1 << (A - 1)) - 1

    y, sat, sal = 0, 0, []
    for rst, val, resta, x in entradas:
        assert -(1 << (W - 1)) <= x < (1 << (W - 1))
        if rst:
            y, sat = 0, 0
        elif val:
            s = y - x if resta else y + x
            y, sat = min(max(s, -LIM), LIM), int(abs(s) > LIM)
        sal.append((y, sat))
    return sal

@cocotb.test()
def test_integrador(dut):
    W, A = 16, 20
    LATENCIA = 1
    clk = dut.clk
    rst = dut.rst
    x_val = dut.x_val
    resta = dut.resta
    x = dut.x
    y = dut.y
    sat = dut.sat

    # Aplicar reset
    cocotb.start_soon(cocotb.fork(rst <= 1))
    await RisingEdge(clk)
    rst <= 0

    entradas = []
    for i in range(10):
        x_val <= randint(0,1)
        resta <= randint(0,1)
        x <= randint(-(2**(W-1)), (2**(W-1)) - 1) # -x de x es 2^(W-1)

        entradas.append((rst.value, x_val.value, resta.value, x.value))

    modelo_sal = integrador_modelo(entradas)
    dut_sal = []

    for i in range(len(modelo_sal)):
        await RisingEdge(clk)
        if LATENCIA == 1:
            assert y.value == modelo_sal[i][0]
            assert sat.value == modelo_sal[i][1]

        dut_sal.append((y.value, sat.value))

    # Compara cada salida con el modelo
    for i in range(len(modelo_sal)):
        if modelo_sal[i] != dut_sal[i]:
            raise TestFailure(f"Salida {i+1} no coincide: esperado {(modelo_sal[i][0], modelo_sal[i][1])}, obtenido {(dut_sal[i][0], dut_sal[i][1])}")
