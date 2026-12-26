from amaranth import *
from amaranth.hdl import convert_register_to_verilog

# Definición de la red bitónica con N=4 números de W=12 bits con signo
N = 4
W = 12

class RedBitonica(Module):
    def __init__(self, clk, rst):
        self.clk = clk
        self.rst = rst
        self.ent_val = Signal()
        self.ent = [Signal((1 << W) - 1) for _ in range(N)]
        self.sal_val = Signal()
        self.sal = [Signal((1 << W) - 1) for _ in range(N)]

        # Definición de las capas
        self.capas = [
            Comparator(self.ent[0], self.ent[1], sign=True),
            Comparator(self.ent[2], self.ent[3], sign=True),
            Mux(Comparator(self.sal[0], self.sal[1], sign=True).o,
                Comparator(self.sal[2], self.sal[3], sign=True).o)
        ]

        # Conexiones
        for i in range(N):
            self.sync += self.capas[i].clk.eq(self.clk)
            self.sync += self.capas[i].rst.eq(self.rst)

        # Registro de salida
        self.registro_sal = [DFlipFlop() for _ in range(N)]  # <--- CORRECCIÓN
        for i in range(N):
            self.sync += [
                self.registro_sal[i].d.eq(self.capas[i].o),
                self.registro_sal[i].rst.eq(self.rst)
            ]

    def elaborate(self, platform):
        m = super().elaborate(platform)

        # Registro de entrada
        registro_ent = [DFlipFlop() for _ in range(N)]
        for i in range(N):
            m.d.comb += registro_ent[i].d.eq(self.ent[i])
            m.d.comb += self.registro_sal[i].clr.eq(~self.rst & ~self.ent_val)

        # Conexiones de salida
        for i in range(N):
            m.d.comb += self.sal[i].eq(registro_ent[i])

        return m

# Definición del comparador
class Comparator(Module):
    def __init__(self, a, b, sign=False):
        self.a = a
        self.b = b
        self.sign = sign
        self.o = Signal()

        # Comparación
        if self.sign:
            self.comparador = LessThan(self.a, self.b)
        else:
            self.comparador = self.a < self.b

        # Conexión de salida
        self.sync += self.o.eq(self.comparador)

# Definición del multiplexor
class Mux(Module):
    def __init__(self, a, b):
        self.a = a
        self.b = b
        self.s = Signal()
        self.o = Signal()

        # Conexión de salida
        self.sync += self.o.eq(self.a if self.s else self.b)

# Definición del registro D FlipFlop
class DFlipFlop(Module):
    def __init__(self):
        self.d = Signal((1 << 12) - 1)
        self.q = Signal((1 << 12) - 1)
        self.clr = Signal()

        # Conexión de salida
        self.sync += self.q.eq(self.d if ~self.clr else 0)

# Exportación del módulo a Verilog
red_bitonica = RedBitonica(clk=Signal(), rst=Signal())
convert_register_to_verilog(red_bitonica, filename="ordenacion.v")
