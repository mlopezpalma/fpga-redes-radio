"""Generador MyHDL de la misma red de 10a: escribe Verilog y VHDL.

Uso: python generador.py  → rtl/ordenacion.v y rtl/ordenacion.vhd (N = 8, W = 8)
"""
import sys
from pathlib import Path

from myhdl import (ConcatSignal, ResetSignal, Signal, always, always_comb,
                   always_seq, block, intbv)

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parent / "10a-ordenacion"))
import redes  # noqa: E402


@block
def compara(clk, a, b, lo, hi):
    """Comparador con su registro: el menor a lo, el mayor a hi."""
    @always(clk.posedge)
    def logica():
        if b < a:
            lo.next = b
            hi.next = a
        else:
            lo.next = a
            hi.next = b
    return logica


@block
def pasa(clk, a, q):
    """Cable sin comparador en esta capa: solo el registro."""
    @always(clk.posedge)
    def logica():
        q.next = a
    return logica


@block
def valido(clk, rst, d, q):
    @always_seq(clk.posedge, reset=rst)
    def logica():
        q.next = d
    return logica


@block
def ordenacion(clk, rst, ent_val, ent, sal_val, sal, n=8, w=8,
               red="par_impar"):
    comparadores = redes.REDES[red](n)
    assert n > 20 or redes.cero_uno(comparadores, n), "la red no ordena"
    x = [ent((i + 1) * w, i * w) for i in range(n)]
    v, bloques = ent_val, []
    for capa in redes.capas(comparadores, n):
        y = [Signal(intbv(0)[w:]) for _ in range(n)]
        for a, b in capa:
            bloques.append(compara(clk, x[a], x[b], y[a], y[b]))
        usados = {c for par in capa for c in par}
        bloques += [pasa(clk, x[i], y[i]) for i in range(n)
                    if i not in usados]
        nv = Signal(bool(0))
        bloques.append(valido(clk, rst, v, nv))
        x, v = y, nv
    todo = ConcatSignal(*reversed(x))

    @always_comb
    def salida():
        sal.next = todo
        sal_val.next = v
    return bloques, salida


def genera(n=8, w=8, red="par_impar", destino=AQUI / "rtl"):
    clk, ent_val, sal_val = Signal(bool(0)), Signal(bool(0)), Signal(bool(0))
    rst = ResetSignal(0, active=1, isasync=False)
    ent, sal = Signal(intbv(0)[n * w:]), Signal(intbv(0)[n * w:])
    for hdl in ("Verilog", "VHDL"):
        inst = ordenacion(clk, rst, ent_val, ent, sal_val, sal, n, w, red)
        inst.convert(hdl=hdl, name="ordenacion", path=str(destino),
                     initial_values=False)
    (destino / "tb_ordenacion.v").unlink(missing_ok=True)
    for f in destino.glob("ordenacion.*"):   # sin ruta ni fecha: reproducible
        lineas = f.read_text(encoding="utf-8").splitlines(keepends=True)
        f.write_text("".join(l for l in lineas if not l.lstrip("/- ").startswith(
            ("File:", "Date:"))), encoding="utf-8")


if __name__ == "__main__":
    genera()
