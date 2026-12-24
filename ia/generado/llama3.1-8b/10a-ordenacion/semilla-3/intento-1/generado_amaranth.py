import amaranth
from amaranth import Module, Signal, Array
from amaranth.back import verilog
from amaranth.lib.coding import (mux, demux,
                                PriorityEncoder, PriorityDecoder)
from amaranth.lib.fsm import NextState

# Definición de la red Batcher de ordenación
def batcher(n, w):
    """Red Batcher de ordenación para n elementos de w bits.

    El resultado sale en sal, con sal_val indicando si el resultado es correcto.
    """
    class Component(amaranth.Module):
        def __init__(self, name, n, w):
            super().__init__(name)
            self.n = n
            self.w = w
            # Entradas: ent (bus plano) y ent_val (indicación de validez)
            self.ent = Signal((n * w,), reset_less=True)
            self.ent_val = Signal(reset=0, active_high=True)
            # Salidas: sal (ordenado, bus plano) y sal_val (indicación de validez)
            self.sal = Signal((n * w,))
            self.sal_val = Signal(reset=0, active_high=True)

            # Red Batcher de ordenación
            self.batcher = batcher(self, n, w)

        def _batcher(self):
            """Red Batcher de ordenación."""
            class Batcher(amaranth.Module):
                def __init__(self, name, n, w):
                    super().__init__(name)
                    self.n = n
                    self.w = w

                    # Comparadores y registro (una capa por ciclo)
                    self.comparador = Array([Signal((2 * w), reset_less=True) for _ in range(n)])
                    self.register = Array([Signal((w), reset_less=True) for _ in range(n)])

                    # Entradas: ent (bus plano) y ent_val (indicación de validez)
                    ent = Signal((n * w,), reset_less=True)
                    ent_val = Signal(reset=0, active_high=True)

                    # Salidas: sal (ordenado, bus plano) y sal_val (indicación de validez)
                    sal = Signal((n * w,))
                    sal_val = Signal(reset=0, active_high=True)

                    # Red Batcher de ordenación
                    self._batcher(ent, ent_val, sal, sal_val)

                def _batcher(self, ent, ent_val, sal, sal_val):
                    """Red Batcher de ordenación."""
                    if n == 1:
                        sal[:] = ent[:]
                        sal_val[:] = ent_val
                    else:
                        # Comparadores y registro (una capa por ciclo)
                        for i in range(n // 2):
                            comparador = self.comparador[i]
                            register = self.register[i]

                            # Entradas: ent (bus plano) y ent_val (indicación de validez)
                            a, b = Array([ent[(i + j) * w:(i + j + 1) * w] for j in range(2)])

                            # Salidas: sal (ordenado, bus plano) y sal_val (indicación de validez)
                            sa, sb = Array([sal[(i + j) * w:(i + j + 1) * w] for j in range(2)])
                            sa_val, sb_val = Array([sal_val[(i + j)] for j in range(2)])

                            # Comparadores
                            with self.sync():
                                self.comparador[i].eq(mux(a < b, a, b))

                            # Registro
                            with self.sync():
                                register.eq(self.comparador[i])

                        # Entradas: ent (bus plano) y ent_val (indicación de validez)
                        a, b = Array([ent[(n - 2 + j) * w:(n - 1 + j) * w] for j in range(2)])

                        # Salidas: sal (ordenado, bus plano) y sal_val (indicación de validez)
                        sa, sb = Array([sal[(n - 2 + j) * w:(n - 1 + j) * w] for j in range(2)])
                        sa_val, sb_val = Array([sal_val[(n - 2 + j)] for j in range(2)])

                        # Comparadores
                        with self.sync():
                            comparador = self.comparador[n // 2]
                            sa.eq(mux(a < b, a, b))
                            sb.eq(comparador)

                        # Registro
                        with self.sync():
                            register = self.register[n // 2]
                            sal[(n - 1) * w:(n) * w] = register

                    # Salidas: sal (ordenado, bus plano) y sal_val (indicación de validez)
                    with self.sync():
                        sal[:] = ent[:]
                        sal_val[:] = ent_val

            return Batcher(self, n, w)

    return Component('ordenacion', n, w)


# Definición de la red
class Ordenacion(Module):
    def __init__(self, name):
        super().__init__(name)
        self.n = 8
        self.w = 8
        # Entradas: ent (bus plano) y ent_val (indicación de validez)
        self.ent = Signal((self.n * self.w,), reset_less=True)
        self.ent_val = Signal(reset=0, active_high=True)
        # Salidas: sal (ordenado, bus plano) y sal_val (indicación de validez)
        self.sal = Signal((self.n * self.w,))
        self.sal_val = Signal(reset=0, active_high=True)

        # Red Batcher de ordenación
        self.batcher = batcher(self, self.n, self.w)


# Generación del fichero Verilog
def main():
    m = Ordenacion('ordenacion')
    verilog.convert(m, name='ordenacion')


if __name__ == '__main__':
    main()

