# import amaranth and required modules
from amaranth import *
from amaranth.synthesis import verilog

# define the module parameters
N = 4
W = 12
LATENCIA = 3

class Ordenacion(Module):
    def __init__(self, clk, rst):
        self.clk = clk
        self.rst = rst
        self.ent_val = Signal()
        self.ent = [Signal(W) for _ in range(N)]
        self.sal_val = Signal()
        self.sal = [Signal(W) for _ in range(N)]

        # create the comparators and multiplexers
        self.comparadores = [Comparator(self.ent[i], self.ent[j]) for i, j in enumerate(range(N))]
        self.multiplexores = [Mux(self.comparadores[i].sal, self.ent[j], self.comparadores[i].sel) for i, j in enumerate(range(N))]

        # create the register stages
        self.registro = [Register(self.clk, self.rst, self.multiplexores[i]) for i in range(LATENCIA)]

        # connect the signals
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

# generate the Verilog code
ordenacion = Ordenacion(clk=Signal(), rst=Signal())
verilog(ordenacion, filename="ordenacion.v")
