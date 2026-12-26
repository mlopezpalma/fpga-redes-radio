from amaranth import Module, Signal, Array
import amaranth
from amaranth.hdl import convert_to_verilog

class Ordenacion(Module):
    def __init__(self, N, W):
        self.N = N
        self.W = W
        self.clk = Signal()
        self.rst = Signal()
        self.ent_val = Signal()
        self.ent = Array([Signal((W + 1), reset_less=True) for _ in range(N)])
        self.sal_val = Signal()
        self.sal = Array([Signal((N * (W + 1)), reset_less=True) for _ in range(N)])

        capas = [redes.capas(redes.REDES["bitonica"](N), N)] * 3
        self.comparadores = []
        for i, capa in enumerate(capas):
            comparador = Module()
            entrada = Array([self.ent[j] for j in range(i, N)])
            salida = Array([self.sal[j] for j in range(N - (N - i))])
            for j in range(len(capa)):
                comparador << comparador.comparator(entrada[j], entrada[(j + 1) % len(capa)], self.clk, self.rst)
                if j < N - (N - i):
                    salida[j] = comparador.out
            self.comparadores.append(comparador)

        self.sync = [
            self.clk.posedge(),
            If(self.rst,
               [self.sal_val.eq(0),
                *[self.sal[i].eq(0) for i in range(N)]])
        ]

        self.sync += [
            If(self.ent_val,
               [self.sal_val.eq(1),
                *[self.sal[i].eq(capa.out) for i, capa in enumerate(capas)]]
               )
        ]

def comparator(ent_a, ent_b, clk, rst):
    out = Signal((ent_a.width + 1), reset_less=True)
    comparador = Module()
    # implementación del comparador
    return out

def comparator_module(N, W, name):
    m = Ordenacion(N, W)
    convert_to_verilog(m, filename=name + ".v")

# Redes de ordenación de 4 números de 12 bits con signo (bitónica).
redes = {
    "bitonica": lambda N: [comparator_module(N, 12, "ordenador_capa_{}".format(i)) for i in range(3)]
}

comparator_module(4, 12, "ordenacion")
