import amaranth
from amaranth import Module, Signal
from amaranth.back import verilog
from amaranth import util as am_util

class ParityTree:
    def __init__(self, width, depth):
        self.width = width
        self.depth = depth

    def elaborate(self, module):
        i = Signal(self.width)
        o = Signal(self.width)

        for _ in range(self.depth - 1):
            p = am_util.Parity(i, width=self.width)
            i = p.o
            module.comb += [
                p.i.eq(o),
                o.eq(p.o)
            ]

        return module

class Ordenacion(Module):
    def __init__(self, n=8, w=8):
        self.n = n
        self.w = w
        self.ent_val = Signal()
        self.ent = [Signal() for _ in range(n * w)]
        self.sal_val = Signal()
        self.sal = [Signal(w) for _ in range(n * w)]

        self.clk = Signal()
        self.rst = Signal()

        self.comparadores = []
        for i in range(6):
            comparador = ParityTree(width=w, depth=1)
            self.submodules += [comparador]
            self.comparadores.append(comparador)

        self.sync = amaranth.Signal()
        self.sync_rst = Signal()

        self.combinational = []
        for i in range(6):
            comparador = self.comparadores[i]
            salida = Signal(w)
            entrada = [self.ent[j * w + (i * 2)] for j in range(n)]
            self.comb += [
                comparador.i.eq(cat(*entrada)),
                comparador.o.eq(salida),
                self.sal_val.eq(comparador.o[0]),
                self.sal[i * w:(i + 1) * w].eq(salida)
            ]

        self.combinational.append(self.sync)

    def elaborate(self, platform):
        m = super().elaborate(platform)
        m.domains += [self.sync]

        # Reset
        m.d.comb += [
            self.rst.eq(self.sync_rst),
            self.ent_val.eq(0),
            self.sal_val.eq(0),
            self.clk.eq(self.sync)
        ]

        # Comportamiento en modo sincrono
        m.d.comb += [
            self.ent_val.eq(1) if self.ent_val != 0 else 0,
            self.sync_rst.eq(self.rst)
        ]

        return m

def cat(*args):
    result = Signal(0)
    for arg in args:
        result = Signal(result.width + arg.width)
        self.comb += [
            result[(result.width - arg.width):].eq(arg),
        ]
    return result

ordenacion = Ordenacion(n=8, w=8)

with open("rtl/ordenacion.v", "w") as f:
    verilog.convert(ordenacion).write(f)
