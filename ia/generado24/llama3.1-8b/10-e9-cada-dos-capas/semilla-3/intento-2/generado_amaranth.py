from amaranth import *
from amaranth.sim import Simulator, Delay
from amaranth.back import verilog

# Parámetros del diseño
N = 8
W = 8
RED = "par_impar"
CADA = 2

class Ordenacion(Elaborated):
    def __init__(self, platform):
        self.clk = Signal()
        self.rst = Signal()
        self.ent_val = Signal()
        self.ent = Signal((N * W), reset_less=True)
        self.sal_val = Signal()
        self.sal = Signal((N * W), reset_less=True)

    def elaborate(self, platform):
        m = Module()

        # Red de ordenación
        red = REDS[RED](N, CADA)(m.submodules.red)
        m.d.comb += [
            self.ent_val.eq(red.ent_val),
            self.sal_val.eq(red.sal_val)
        ]

        # Registro detrás de las capas múltiplo de R y detrás de la última
        registros = []
        for i in range(N):
            registro = Signal((N * W), reset_less=True)
            m.d.comb += [
                registro.eq(self.ent if (i + 1) % CADA == 0 else red.registros[i])
            ]
            registros.append(registro)

        # Salida ordenada
        m.d.comb += self.sal.eq(registros[-1])

        return m

# Diccionario de redes de ordenación
REDS = {
    "par_impar": lambda n, r: BatcherParImpar(n, r)
}

class BatcherParImpar(Elaborated):
    def __init__(self, n, r):
        self.n = n
        self.r = r

    def elaborate(self, platform):
        m = Module()

        # Capas de la red
        capas = []
        for i in range(self.n):
            capa = BatcherParImparCapa(m, i)
            m.submodules += [capa]
            capas.append(capa)

        # Registro detrás de cada capa
        registros = []
        for i in range(len(capas)):
            registro = Signal((self.n * self.r), reset_less=True)
            m.d.comb += [
                registro.eq(self.registros[i - 1] if i > 0 else self.ent_val,
                            self.registros[-1])
            ]
            registros.append(registro)

        # Salida de cada capa
        for i in range(len(capas)):
            m.d.comb += capas[i].sal_val.eq(registros[i])

        return m

class BatcherParImparCapa(Elaborated):
    def __init__(self, m, i):
        self.i = i
        self.m = m

    def elaborate(self, platform):
        m = Module()

        # Entrada y salida de la capa
        m.d.comb += [
            self.ent_val.eq(self.sal_val if self.i == 0 else self.registros[i - 1]),
            self.sal_val.eq(self.registros[-1])
        ]

        return m

# Generación del Verilog
ordenacion = Ordenacion(None)
verilog.convert(ordenacion, filename="ordenacion.v")
