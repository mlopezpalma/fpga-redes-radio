from amaranth import *

N = 8
W = 8
LATENCIA = 6

class Ordenacion(Elaboratable):
    def __init__(self, n=N, w=W):
        self.n = n
        self.w = w
        
        self.ent_val = Signal()
        self.ent = Signal(unsigned(n * w))
        self.sal_val = Signal()
        self.sal = Signal(unsigned(n * w))

    def elaborate(self, platform):
        m = Module()

        capas = [range(self.n) for _ in range(LATENCIA)]
        
        @m.always_comb
        def comb():
            if self.ent_val:
                data = self.ent
                for i in range(LATENCIA):
                    for j in range(capas[i][0], capas[i][-1]):
                        k = j * self.w + (self.w // 2)
                        l = k + self.w // 2
                        if ((data[k] > data[l]) != m.d.sync[self.sal_val]):
                            m.d.sync += [
                                data[k].eq(data[k] ^ data[l]),
                                data[l].eq(data[k] ^ data[l]),
                                data[k].eq(data[k] ^ data[l])
                            ]
            else:
                m.d.sync += [self.sal.eq(0)]

        return m

c = Ordenacion()
v = amaranth.back.verilog.convert(c, name="ordenacion")
with open("rtl/ordenacion.v", "w") as f:
    f.write(v)
