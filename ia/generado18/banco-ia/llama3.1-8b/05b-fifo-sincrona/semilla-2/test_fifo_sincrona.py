import cocotb
from cocotb.triggers import RisingEdge
from cocotb.clock import Clock
import random
import numpy as np

class FifoSincronaTest:
    def __init__(self, dut):
        self.dut = dut
        self.AW = 16
        self.A = 20
        self.LIM = (1 << (self.A-1)) - 1
        self.model = FifoSincrona(self.AW)
        
        # Generate clock
        self.clock = Clock(dut.clk, 10, units="ns")  # assuming 10 ns period

    @cocotb.test()
    def test_fifo_sincrona_reset(self):
        yield RisingEdge(self.dut.clk)
        yield RisingEdge(self.dut.clk)  # 2 cycles for reset to take effect
        self.assertEqual(self.dut.y, 0)
        self.assertEqual(self.dut.sat, 0)

    @cocotb.test()
    def test_fifo_sincrona_lleno(self):
        # Test case: fifo llena de datos
        din = (1 << (self.AW-1)) - 1
        esc = 1
        lee = 0

        yield RisingEdge(self.dut.clk)
        self.model.flanco(esc, din, lee)

        yield RisingEdge(self.dut.clk)
        self.assertEqual(self.dut.y, din)
        self.assertEqual(self.dut.sat, 0)

    @cocotb.test()
    def test_fifo_sincrona_vacio(self):
        # Test case: fifo vacio
        esc = 0
        lee = 1

        yield RisingEdge(self.dut.clk)
        self.model.flanco(esc, 0, lee)

        yield RisingEdge(self.dut.clk)
        self.assertEqual(self.dut.y, 0)
        self.assertEqual(self.dut.sat, 0)

    @cocotb.test()
    def test_fifo_sincrona_escritura(self):
        # Test case: escritura en fifo
        din = (1 << (self.AW-1)) - 2
        esc = 1
        lee = 0

        yield RisingEdge(self.dut.clk)
        self.model.flanco(esc, din, lee)

        yield RisingEdge(self.dut.clk)
        self.assertEqual(self.dut.y, din)
        self.assertEqual(self.dut.sat, 0)

    @cocotb.test()
    def test_fifo_sincrona_lectura(self):
        # Test case: lectura en fifo
        din = (1 << (self.AW-1)) - 2
        esc = 1
        lee = 1

        yield RisingEdge(self.dut.clk)
        self.model.flanco(esc, din, lee)

        yield RisingEdge(self.dut.clk)
        self.assertEqual(self.dut.y, din)
        self.assertEqual(self.dut.sat, 0)

    @cocotb.test()
    def test_fifo_sincrona_aleatorio(self):
        # Test case: escritura y lectura aleatorias
        AW = 16
        D = (1 << AW) - 1
        semilla = 5

        entradas = []
        for k in range(1000):
            esc = random.random() < 0.9
            lee = random.random() < 0.8
            din = random.randint(-D, D)
            entradas.append((bool(esc), din, bool(lee)))

        self.model.flanco(entradas[0][0], entradas[0][1], entradas[0][2])

        for k in range(len(entradas)):
            e, l = self.model.flanco(entradas[k][0], entradas[k][1], entradas[k][2])
            dout_model = None
            if l:
                dout_model = self.model.mem[self.model.pl % (2 * D)]
            dout_dut = int(self.dut.y)
            valido_model = int(l)
            valido_dut = int(self.dut.valido)
            llena_model = int(self.model.llena())
            vacia_model = int(self.model.vacia())
            ocupacion_model = self.model.ocupacion()
            ocupacion_dut = int(self.dut.sat)

            if dout_model != dout_dut:
                raise AssertionError(f"Ciclo {k}: dout_model={dout_model} != dout_dut={dout_dut}")
            if valido_model != valido_dut:
                raise AssertionError(f"Ciclo {k}: valido_model={valido_model} != valido_dut={valido_dut}")
            if llena_model != int(self.dut.resta):
                raise AssertionError(f"Ciclo {k}: llena_model={llena_model} != resta_dut={int(self.dut.resta)}")
            if vacia_model != int(not self.dut.x_val):
                raise AssertionError(f"Ciclo {k}: vacia_model={vacia_model} != x_val_dut={int(self.dut.x_val)}")
            if ocupacion_model != ocupacion_dut:
                raise AssertionError(f"Ciclo {k}: ocupacion_model={ocupacion_model} != ocupacion_dut={ocupacion_dut}")

    def start(self):
        cocotb.start_soon(self.clock.start())

def test_fifo_sincrona():
    dut = cocotb.test()  # get the DUT
    test = FifoSincronaTest(dut)
    test.start()

test_fifo_sincrona()
