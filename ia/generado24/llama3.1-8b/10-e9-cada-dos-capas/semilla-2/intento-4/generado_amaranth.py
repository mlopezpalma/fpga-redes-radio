from amaranth import Module, Signal, Array
import numpy as np

class Ordenacion(Module):
    def __init__(self, N=8, W=8, R=2, cada=R):
        self.clk = Signal()
        self.rst = Signal()
        self.ent_val = Signal()  # valor de entrada
        self.ent = Array([Signal(W) for _ in range(N)])  # vector de entradas
        self.sal_val = Signal()  # valor de salida
        self.sal = Array([Signal(W) for _ in range(N)])   # vector de salidas

        self.cada = cada
        self.R = R
        self.N = N
        self.W = W
        self.D = len(redes.capas(redes.REDES["par_impar"](N), N))
        self.LATENCIA = -(-self.D // self.cada)           # 3 ciclos con D = 6

        self.salto = Signal(range(self.N))               # registro de salto
        self.i = Signal(range(self.N))                    # índice de salida

        self.comparador = np.zeros((self.LATENCIA, W), dtype=int)
        self.correccion = np.zeros((1, W), dtype=int)

    def elaborate(self, platform):
        m = super().elaborate(platform)

        # Compara cada elemento con el siguiente y lo almacena en comparador
        with m.If(self.i < self.N - 1):
            m.d.sync += [
                self.ent[self.i].eq(self.comparador[self.LATENCIA-1-self.i])
            ]

        # Si la comparación es menor, el siguiente elemento se mueve al final
        with m.Elif(self.comparador[self.LATENCIA-2] < self.comparador[self.LATENCIA-1]):
            m.d.sync += [
                self.correccion[0].eq(self.comparador[self.LATENCIA-1])
            ]

        # El siguiente elemento se mueve al final si el comparador está vacío
        with m.Elif(~np.any(self.comparador)):
            m.d.sync += [
                self.correccion[0].eq(self.comparador[self.LATENCIA-1])
            ]

        # El siguiente elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion[0]):
            m.d.sync += [
                self.correccion[0].eq(self.comparador[self.LATENCIA-1])
            ]

# El código que sigue es para exportar el diseño a Verilog
from amaranth import convert

ordenacion = Ordenacion(N=8, W=8, R=2, cada=2)
verilog = convert(ordenacion, target="verilog")

with open("ordenacion.v", "w") as f:
    f.write(verilog)
