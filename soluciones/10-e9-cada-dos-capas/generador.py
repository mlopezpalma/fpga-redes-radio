"""Ejercicio 9 del capítulo 10: la red de 10a con un registro cada R capas.

Uso: python generador.py [R]  → rtl/ordenacion.v (N = 8, W = 8, par_impar, R = 2)
"""
import sys
from pathlib import Path

from amaranth import Cat, Module, Mux, Signal
from amaranth.back import verilog
from amaranth.lib import wiring
from amaranth.lib.wiring import In, Out

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[1] / "hdl" / "10a-ordenacion"))
import redes  # noqa: E402


class Ordenacion(wiring.Component):
    def __init__(self, n=8, w=8, red="par_impar", cada=2):
        comparadores = redes.REDES[red](n)
        assert redes.cero_uno(comparadores, n), "la red no ordena"
        self.n, self.w, self.cada = n, w, cada
        self.capas = redes.capas(comparadores, n)
        super().__init__({"ent_val": In(1), "ent": In(n * w),
                          "sal_val": Out(1), "sal": Out(n * w)})

    def elaborate(self, platform):
        m = Module()
        w, d = self.w, len(self.capas)
        x = [self.ent[i * w:(i + 1) * w] for i in range(self.n)]
        val = self.ent_val
        for k, capa in enumerate(self.capas):
            y = list(x)
            for a, b in capa:
                menor = Signal(name=f"m{k}_{a}_{b}")
                m.d.comb += menor.eq(x[b] < x[a])
                y[a] = Mux(menor, x[b], x[a])
                y[b] = Mux(menor, x[a], x[b])
            if (k + 1) % self.cada == 0 or k == d - 1:   # registro
                r = [Signal(w, name=f"c{k}_{i}", reset_less=True)
                     for i in range(self.n)]
                v = Signal(name=f"v{k}")
                m.d.sync += [ri.eq(yi) for ri, yi in zip(r, y)]
                m.d.sync += v.eq(val)
                x, val = r, v
            else:                                         # solo cables
                x = y
        m.d.comb += [self.sal.eq(Cat(*x)), self.sal_val.eq(val)]
        return m


if __name__ == "__main__":
    cada = int(sys.argv[1]) if len(sys.argv) > 1 else 2
    (AQUI / "rtl" / "ordenacion.v").write_text(verilog.convert(
        Ordenacion(cada=cada), name="ordenacion", emit_src=False))
