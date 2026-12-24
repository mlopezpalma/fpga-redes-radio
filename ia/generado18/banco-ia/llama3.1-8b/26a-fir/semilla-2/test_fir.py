import cocotb
from pathlib import Path
from test_fir_modelo import fir

N = 41          # tomas
WX = 16         # bits de la entrada
WC = 18         # bits de los coeficientes
FRAC = 17       # bits fraccionarios de los coeficientes (Q1.17)
WA = 34         # bits de las sumas parciales (wa_minimo de los coeficientes)
WO = 16         # bits de la salida
LATENCIA = 4    # flancos desde que se acepta x hasta que sale y

@cocotb.test()
async def test_fir(dut):
    # Generar reloj del puerto clk
    clock = cocotb.fork(Clock(10, 2).start())

    # Aplicar reset
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Estímulos dirigidos (casos límite): máximo y mínimo de la entrada y de los coeficientes
    c = lee_hex()
    xs = [2 ** (WX - 1) - 1, 2 ** (WX - 1), 0, -(2 ** (WX - 1)), -(2 ** (WX - 1) - 1)]
    ys = fir(xs, c)
    for i in range(N):
        dut.x[i].value = xs[i]
        dut.x_val.value = 1
        await RisingEdge(dut.clk)
    for i in range(N):
        assert dut.y[i].value == ys[i]

    # Estímulos aleatorios con semilla fija
    import random
    random.seed(0)
    xs = [random.randint(-2 ** (WX - 1), 2 ** (WX - 1)) for _ in range(N)]
    dut.x_val.value = 1
    ys_modelo = fir(xs, c)
    for i in range(N):
        dut.x[i].value = xs[i]
        await RisingEdge(dut.clk)
    for i in range(LATENCIA, N + LATENCIA):
        assert dut.y[i - LATENCIA].value == ys_modelo[i]

def lee_hex(ruta=Path(__file__).parent / "rtl" / "fir_coef.hex", wc=WC):
    c = []
    for linea in Path(ruta).read_text().split():
        v = int(linea, 16)
        c.append(v - (1 << wc) if v >> (wc - 1) else v)
    return c

