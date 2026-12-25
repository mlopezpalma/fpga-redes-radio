# generador.py del ejercicio 9: ordenación de N números de W bits, latencia ⌈D / R⌉ ciclos

from amaranth import Module
from amaranth.hdl import convert_to_verilog as _convert_to_verilog
import amaranth

class Ordenacion(Module):
    def __init__(self, name):
        self.name = name
        self.clk = Signal()
        self.rst = ResetSignal()
        self.ent_val = Signal()
        self.ent = [Signal((8), reset_less=True) for _ in range(8)]
        self.sal_val = Signal()
        self.sal = [Signal((8), reset_less=True) for _ in range(8)]

        self.comparador = redes.REDES["par_impar"](8)
        self.capas = redes.capas(self.comparador, 8)

        self.io = [
            self.clk,
            self.rst,
            self.ent_val,
            self.ent,
            self.sal_val,
            self.sal
        ]

    def elabora(self):
        # reset
        with self.sync.full_reset():
            for i in range(8):
                self.sal[i].eq(0)

        # entrada
        entradas = [self.ent[i] for i in range(8)]
        salida = Signal((8), reset_less=True)
        for capa in self.capas:
            if isinstance(capa, redes.ParaImpar):
                entradas, salida = capa.combinado(entradas, salida)
            else:
                raise ValueError(f"Capa {type(capa)} no implementada")
        self.sal_val.eq(1)
        for i in range(8):
            self.sal[i].eq(salida >> (i * 8))

# modelo de la red de ordenación
class Redes:
    @staticmethod
    def par_impar(n, w=8):
        class ParImpar(Module):
            def __init__(self):
                self.entradas = [Signal((w), reset_less=True) for _ in range(n)]
                self.salida = Signal((w), reset_less=True)
                self.io = [
                    *self.entradas,
                    self.salida
                ]

            def elabora(self):
                # combinado de la capa: si el número es par, su valor se multiplica por 2
                # y se suma al siguiente número; si es impar, su valor se multiplica por 3
                # y se suma al siguiente número.
                self.salida.eq(sum(
                    (x & ((1 << w) - 1)) * (2 if i % 2 == 0 else 3)
                    for i, x in enumerate(self.entradas)
                ))

        return ParImpar()

    @staticmethod
    def capas(red, n):
        # se calcula el número de ciclos D = N * W / R y se generan las capas correspondientes.
        d = -(-n * 8 // 2)  # ⌈N * W / R⌉
        return [red() for _ in range(d)]

# exportar a Verilog el módulo ordenacion
ordenacion = Ordenacion("ordenacion")
convert_to_verilog(ordenacion, ports=ordenacion.io)
