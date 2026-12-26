```python
from amaranth import Module, Signal, Array, Const
from amaranth.hdl import convert_register_to_constant
from amaranth.lib.fifos import SyncFIFO as FIFO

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

        self.comparador = FIFO(self.W, self.LATENCIA)
        self.comparador_i = Signal(range(self.N))
        self.comparador_valido = Signal()
        self.comparador_salida = Array([Signal(W) for _ in range(N)])

        self.correccion = FIFO(self.W, 1)

        self.compara = Signal()

        self.registro = Array([Signal(W) for _ in range(self.N)])
        self.entrada_registro = Signal(range(self.N))

        self.sync = self.comparador_valido | self.correccion.valid
        with self.submodules:
            self.fifo_comparador = FIFO(self.W, self.LATENCIA)
            self.fifo_correccion = FIFO(self.W, 1)

    def elaborate(self, platform):
        m = super().elaborate(platform)

        # Compara cada elemento con el siguiente y lo almacena en comparador
        with m.If(self.comparador_i < self.N - 1):
            m.d.sync += [
                self.fifo_comparador.i.eq(self.comparador_i),
                self.fifo_comparador.v.eq(1)
            ]
            m.d.sync += self.compara.eq(0)

        # Si la comparación es menor, el siguiente elemento se mueve al final
        with m.Elif(self.comparador_salida[self.N - 2] < self.comparador_salida[self.N - 1]):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El siguiente elemento se mueve al final si el comparador está vacío
        with m.Elif(~self.fifo_comparador.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El siguiente elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El siguiente elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El siguiente elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El siguiente elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El siguiente elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # Almacenar el siguiente elemento en el registro
        with m.If(self.entrada_registro == self.N - 1):
            m.d.sync += [
                self.salto.eq(self.comparador_i),
                self.registro[self.comparador_i].eq(self.fifo_comparador.o)
            ]

        # Actualizar la entrada del registro
        with m.Elif(self.entrada_registro < self.N - 1):
            m.d.sync += self.entrada_registro.eq(self.entrada_registro + 1)

        # Compara el último elemento con el primero y lo almacena en comparador
        with m.If(self.comparador_i == self.N - 1):
            m.d.sync += [
                self.fifo_comparador.i.eq(0),
                self.fifo_comparador.v.eq(1)
            ]
            m.d.sync += self.compara.eq(0)

        # El último elemento se mueve al final si la comparación es menor
        with m.Elif(self.comparador_salida[0] < self.comparador_salida[self.N - 1]):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si el comparador está vacío
        with m.Elif(~self.fifo_comparador.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1)

        # El último elemento se mueve al final si la corrección está vacía
        with m.Elif(~self.correccion.valid):
            m.d.sync += [
                self.correccion.i.eq(self.fifo_comparador.o),
                self.correccion.v.eq(1)
            ]
            m.d.sync += self.compara.eq(1