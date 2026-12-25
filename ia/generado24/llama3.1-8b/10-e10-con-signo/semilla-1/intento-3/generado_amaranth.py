#!/usr/bin/env python
# Import the required modules
import amaranth
from amaranth import *
from amaranth.back import verilog
from amaranth.assertions import *

# Define the module parameters
N = 4
W = 12
LATENCIA = 3

class Comparator(Module):
    def __init__(self, a, b):
        self.a = a
        self.b = b
        from amaranth.hdl.bits import ~
        self.sel = Signal()
        self.sal = Signal(W)

        self.comparador = LessThan(self.a, self.b)
        self.combinational += [
            self.sal.eq((~self.comparador) & (1 << W - 1))
        ]

class Mux(Module):
    def __init__(self, a, b, sel):
        self.a = a
        self.b = b
        self.sel = sel
        self.sal = Signal(W)

        self.combinational += [
            self.sal.eq(self.a if self.sel else self.b)
        ]

class Register(Module):
    def __init__(self, clk, rst, d):
        self.clk = clk
        self.rst = rst
        self.d = d
        self.sal = Signal(W)

        self.registro = DFFSR(clk, rst, d, sal=self.sal)

# Define the Ordenacion module
class Ordenacion(Module):
    def __init__(self, clk, rst):
        self.clk = clk
        self.rst = rst
        self.ent_val = Signal()
        self.ent = [Signal(W) for _ in range(N)]
        self.sal_val = Signal()
        self.sal = [Signal(W) for _ in range(N)]

        # Create the comparators and multiplexers
        self.comparadores = [Comparator(self.ent[i], self.ent[j]) for i, j in enumerate(range(N))]
        self.multiplexores = [Mux(self.comparadores[i].sal, self.ent[j], self.comparadores[i].sel) for i, j in enumerate(range(N))]

        # Create the register stages
        self.registro = [Register(self.clk, self.rst, self.multiplexores[i]) for i in range(LATENCIA)]

        # Connect the signals
        self.sync += [
            self.ent_val.eq(0),
            self.sal_val.eq(0)
        ]

        self.combinational += [
            self.registro[0].en.eq(self.ent_val),
            self.registro[1].en.eq(self.registro[0].sal_val),
            self.registro[2].en.eq(self.registro[1].sal_val),
            self.sal_val.eq(self.registro[2].sal_val)
        ]

        for i in range(N):
            self.combinational += [
                self.registro[0].d[i].eq(self.ent[i]),
                self.registro[1].d[i].eq(self.registro[0].sal[i]),
                self.registro[2].d[i].eq(self.registro[1].sal[i])
            ]

        for i in range(LATENCIA):
            self.combinational += [
                self.registro[i].clk.eq(self.clk),
                self.registro[i].rst.eq(self.rst)
            ]

# Generate the Verilog code
ordenacion = Ordenacion(clk=Signal(), rst=Signal())
verilog(ordenacion, filename="ordenacion.v")
