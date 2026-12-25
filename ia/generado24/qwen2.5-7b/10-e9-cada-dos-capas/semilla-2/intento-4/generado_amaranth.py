from amaranth import *
import math

class Ordenacion(Elaboratable):
    def __init__(self, clk_period="10ns"):
        self.clk_period = clk_period
        self.clk = Signal()
        self.rst = Signal()
        self.ent_val = Signal()
        self.ent = Array([Signal(8) for _ in range(8)])
        self.sal_val = Signal()
        self.sal = Array([Signal(8) for _ in range(8)])

    def elaborate(self, platform):
        m = Module()

        N = 8
        W = 8
        RED = "par_impar"
        CADA = 2
        D = len(redes.capas(redes.REDES[RED](N), N))
        LATENCIA = -(-D // CADA)

        # Registro solo detrás de las capas múltiplo de R y detrás de la última
        latencia = 0
        for layer_index, _ in enumerate(redes.capas(redes.REDES[RED](N), N)):
            if (layer_index + 1) % CADA == 0 or layer_index == len(redes.capas(redes.REDES[RED](N), N)) - 1:
                latencia += 1

        reg_ent = Array([Signal(W * N) for _ in range(latencia)])
        reg_sal = Array([Signal(W * N) for _ in range(latencia)])

        with m.If(self.rst):
            for i in range(latencia):
                m.d.sync += reg_ent[i].eq(0)

        with m.For(i in range(N)):
            m.d.comb += self.ent[i].eq(reg_ent[0][i * W:(i + 1) * W])

        with m.Switch(self.rst):
            with m.Case(1):
                for i in range(latencia):
                    m.d.sync += reg_sal[i].eq(reg_ent[i])
            with m.Default():
                for i in range(latencia - 1):
                    m.d.sync += reg_sal[i + 1].eq(reg_ent[i])

        m.d.comb += self.sal_val.eq(0)
        with m.If(self.rst == 0 and latencia > 0):
            m.d.sync += self.sal_val.eq(1)

        for i in range(latencia - 1, -1, -1):
            with m.Switch(i):
                with m.Case(latencia - 1):
                    m.d.comb += reg_sal[i].eq(reg_ent[i])
                with m.Default():
                    m.d.sync += reg_sal[i].eq(reg_sal[i + 1])

        for i in range(N):
            m.d.comb += self.sal[i].eq(reg_sal[latencia - 1][i * W:(i + 1) * W])

        return m

def main():
    dut = Ordenacion()
    verilog_code = Elaborator(dut).convert(hdl="Verilog").text
    with open("ordenacion.v", "w") as f:
        f.write(verilog_code)

if __name__ == "__main__":
    main()
