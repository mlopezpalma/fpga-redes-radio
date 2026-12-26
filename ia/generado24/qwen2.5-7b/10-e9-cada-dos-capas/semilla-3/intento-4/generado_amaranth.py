from amaranth import *
from amaranth.lib.data import Record

class Ordenacion(Elaboratable):
    def __init__(self, N=8, W=8, red="par_impar", R=2):
        self.N = N
        self.W = W
        self.red = redes.REDES[red](N)
        self.R = R
        self.clk = Signal()
        self.rst = Signal()
        self.ent_val = Signal()
        self.ent = Record([("data", W * N) for _ in range(N)])
        self.sal_val = Signal()
        self.sal = Record([("data", W * N) for _ in range(N)])

    def elaborate(self, platform):
        m = Module()

        # Registro solo detrás de las capas múltiplo de R y detrás de la última
        reg_ent = [Signal(self.W * self.N) for _ in range((self.N + self.R - 1) // self.R)]
        reg_sal = [Signal(self.W * self.N) for _ in range((self.N + self.R - 1) // self.R)]

        m.d.comb += [
            self.ent_val.eq(0),
            self.sal_val.eq(0)
        ]

        # Procesamiento
        with m.FSM() as fsm:
            with m.State("RESET"):
                if len(self.red.capas) == 0:
                    m.next = "WAIT"
                else:
                    m.next = "PROCESS"

            with m.State("WAIT"):
                m.d.sync += [
                    self.sal_val.eq(1),
                    *[(reg_sal[i].eq(reg_ent[i]) for i in range(len(reg_sal)))]
                ]
                if len(self.red.capas) - 1 == 0:
                    m.next = "FINAL"
                else:
                    m.next = "WAIT"

            with m.State("PROCESS"):
                with m.If(len(self.red.capas) > 0):
                    for capa in range(len(self.red.capas)):
                        if (capa + 1) % self.R == 0 or capa + 1 == len(self.red.capas):
                            m.d.sync += reg_ent[capa // self.R].eq(reg_sal[capa // self.R])
                with m.If(len(self.red.capas) > 0 and len(self.red.capas) - 1 == 0):
                    m.next = "FINAL"
                with m.Else():
                    m.next = "WAIT"

            with m.State("FINAL"):
                for i in range(len(self.red.capas)):
                    m.d.sync += reg_sal[i].eq(reg_ent[i])
                m.next = "RESET"

        # Conexiones de la red
        for capa, (entrada, salida) in enumerate(zip(self.red.entradas, self.red.salidas)):
            if capa < len(self.red.capas):
                m.d.comb += [
                    entrada.eq(reg_ent[capa // self.R]),
                    reg_sal[capa // self.R].eq(salida)
                ]

        return m

def main():
    dut = Ordenacion()
    verilog_code = Elaborator()(dut).to_verilog(dut.name, ports=dut.ports())
    with open("ordenacion.v", "w") as f:
        f.write(verilog_code)

if __name__ == "__main__":
    main()
