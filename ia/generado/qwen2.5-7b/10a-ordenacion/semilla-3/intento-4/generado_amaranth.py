from amaranth import *
from amaranth.back.verilog import convert

class Ordenacion(Elaboratable):
    def __init__(self, n=8, w=8):
        self.n = n
        self.w = w
        self.ent_val = Signal()
        self.sal_val = Signal()
        self.ent = Signal(unsigned(n * w))
        self.sal = Signal(unsigned(n * w))

    def elaborate(self, platform):
        m = Module()

        with m.Switch(self.ent_val):
            for i in range(self.n):
                with m.Case(1):
                    m.d.comb += [
                        self.sal[i * self.w:(i + 1) * self.w].eq(self.ent[i * self.w:(i + 1) * self.w]),
                        If(i == self.n - 1,
                            self.sal_val.eq(1)
                        )
                    ]
        return m

def main():
    module = Ordenacion(n=8, w=8)
    verilog_code = convert(module, name="ordenacion", ports=[module.ent_val, module.ent, module.sal_val, module.sal])
    with open("rtl/ordenacion.v", "w") as f:
        f.write(verilog_code)

if __name__ == "__main__":
    main()
