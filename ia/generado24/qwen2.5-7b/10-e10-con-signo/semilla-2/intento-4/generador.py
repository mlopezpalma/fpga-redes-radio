"""Ejercicio 10 del capítulo 10: red bitónica de N = 4 números con signo.

Uso: python generador.py  → rtl/ordenacion.v (N = 4, W = 12, bitonica)
"""
import sys
from pathlib import Path

from amaranth import Cat, Module, Mux, Signal, signed
from amaranth.back import verilog
from amaranth.lib import wiring
from amaranth.lib.wiring import In, Out

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[1] / "hdl" / "10a-ordenacion"))
import redes  # noqa: E402


class OrdenacionConSigno(wiring.Component):
    def __init__(self, n=4, w=12, red="bitonica"):
        comparadores = redes.REDES[red](n)
        assert redes.cero_uno(comparadores, n), "la red no ordena"
        self.n, self.w = n, w
        self.capas = redes.capas(comparadores, n)
        super().__init__({"ent_val": In(1), "ent": In(n * w),
                          "sal_val": Out(1), "sal": Out(n * w)})

    def elaborate(self, platform):
        m = Module()
        w = self.w
        # as_signed(): el mismo bus, leído en complemento a dos
        x = [self.ent[i * w:(i + 1) * w].as_signed() for i in range(self.n)]
        val = self.ent_val
        for k, capa in enumerate(self.capas):
            y = list(x)
            for a, b in capa:
                menor = Signal(name=f"m{k}_{a}_{b}")
                m.d.comb += menor.eq(x[b] < x[a])     # comparación con signo
                y[a] = Mux(menor, x[b], x[a])
                y[b] = Mux(menor, x[a], x[b])
            r = [Signal(signed(w), name=f"c{k}_{i}", reset_less=True)
                 for i in range(self.n)]
            v = Signal(name=f"v{k}")
            m.d.sync += [ri.eq(yi) for ri, yi in zip(r, y)]
            m.d.sync += v.eq(val)
            x, val = r, v
        m.d.comb += [self.sal.eq(Cat(*x)), self.sal_val.eq(val)]
        return m


if __name__ == "__main__":
    (AQUI / "rtl" / "ordenacion.v").write_text(verilog.convert(
        OrdenacionConSigno(), name="ordenacion", emit_src=False))
