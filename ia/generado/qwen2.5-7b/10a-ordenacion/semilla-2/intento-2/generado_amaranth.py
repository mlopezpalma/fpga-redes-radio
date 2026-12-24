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

        # Registro de entrada
        reg_ent = Signal(unsigned(self.n * self.w))
        m.d.sync += If(self.ent_val,
                       reg_ent.eq(self.ent)
                       )

        # Comparadores y registros para capas
        capas = []
        for i in range(LATENCIA):
            comparadores = []
            for j in range((self.n // 2) - (i == LATENCIA - 1)):
                cmp = Signal()
                m.d.comb += cmp.eq(
                    If(i < LATENCIA - 1,
                       (reg_ent[j * self.w:(j + 1) * self.w] > reg_ent[(j + 1) * self.w:(j + 2) * self.w])
                       )
                   )
                m.d.sync += [
                    If(cmp,
                       If(i < LATENCIA - 1,
                          reg_ent[j * self.w:(j + 1) * self.w].eq(reg_ent[(j + 1) * self.w:(j + 2) * self.w]),
                          reg_ent[(j + 1) * self.w:(j + 2) * self.w].eq(reg_ent[j * self.w:(j + 1) * self.w])
                       )
                    )
                ]
            capas.append(comparadores)

        # Salida
        m.d.comb += [
            If(self.sal_val,
               self.sal.eq(reg_ent)
            )
        ]

        return m

def main():
    ord = Ordenacion(n=8, w=8)
    convert(ord, name="ordenacion", ports=[ord.ent_val, ord.sal_val, ord.ent, ord.sal], platform=None, verify=True).write("rtl/ordenacion.v")

if __name__ == "__main__":
    main()
