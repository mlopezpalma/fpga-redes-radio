"""Generador Amaranth de la red de ordenación segmentada (10a).

Uso: python generador.py [N] [W] [red]  → rtl/ordenacion.v (8 8 par_impar)
"""
import sys
from pathlib import Path

from amaranth import Cat, Module, Mux, Signal
from amaranth.back import verilog
from amaranth.lib import wiring
from amaranth.lib.wiring import In, Out

import redes


class Ordenacion(wiring.Component):
    """N números sin signo de W bits; sal[0] es el menor. Una capa por ciclo."""

    def __init__(self, n=8, w=8, red="par_impar"):
        comparadores = redes.REDES[red](n)
        # al elaborar, con 2^n vectores en enteros de 2^n bits (hasta n = 20):
        # una red que no ordena no llega a Verilog
        assert n > 20 or redes.cero_uno(comparadores, n), "la red no ordena"
        self.n, self.w = n, w
        self.capas = redes.capas(comparadores, n)
        super().__init__({"ent_val": In(1), "ent": In(n * w),
                          "sal_val": Out(1), "sal": Out(n * w)})

    def elaborate(self, platform):
        m = Module()
        w = self.w
        x = [self.ent[i * w:(i + 1) * w] for i in range(self.n)]
        val = self.ent_val
        for k, capa in enumerate(self.capas):
            y = list(x)                       # los cables sin comparador pasan
            for a, b in capa:
                menor = Signal(name=f"m{k}_{a}_{b}")
                m.d.comb += menor.eq(x[b] < x[a])   # un restador de W bits
                y[a] = Mux(menor, x[b], x[a])
                y[b] = Mux(menor, x[a], x[b])
            r = [Signal(w, name=f"c{k}_{i}", reset_less=True)
                 for i in range(self.n)]
            v = Signal(name=f"v{k}")          # la validez sí tiene reset
            m.d.sync += [ri.eq(yi) for ri, yi in zip(r, y)]
            m.d.sync += v.eq(val)
            x, val = r, v
        m.d.comb += [self.sal.eq(Cat(*x)), self.sal_val.eq(val)]
        return m


def genera(n=8, w=8, red="par_impar", destino=None):
    texto = verilog.convert(Ordenacion(n, w, red), name="ordenacion",
                            emit_src=False)
    if destino:
        Path(destino).write_text(texto, encoding="utf-8")
    return texto


if __name__ == "__main__":
    a = sys.argv[1:]
    n, w = (int(a[0]), int(a[1])) if len(a) >= 2 else (8, 8)
    red = a[2] if len(a) >= 3 else "par_impar"
    genera(n, w, red, Path(__file__).parent / "rtl" / "ordenacion.v")
