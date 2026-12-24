import cocotb
from cocotb.triggers import RisingEdge
from cocotb.clock import Clock
from pathlib import Path
import random
import unittest

# Modelo de referencia
N = 41          # tomas
WX = 16         # bits de la entrada
WC = 18         # bits de los coeficientes
FRAC = 17       # bits fraccionarios de los coeficientes (Q1.17)
WA = 34         # bits de las sumas parciales (wa_minimo de los coeficientes)
WO = 16         # bits de la salida
LATENCIA = 4    # flancos desde que se acepta x hasta que sale y

class TestFIR(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        # Generar el reloj del puerto clk
        clk = Clock(cls.dut.clk, 10, units="ns")  # 100 MHz
        cocotb.start_soon(clk.start())

        # Aplicar reset
        cls.dut.rst.setimmediate_value(1)
        yield RisingEdge(cls.dut.clk)
        cls.dut.rst.setimmediate_value(0)

    @cocotb.test()
    def test_peor_caso(self):
        # Entrada que lleva la salida a la cota L1
        x = [self.get_peor_caso(k) for k in range(N)]
        self.dut.x_val.value = 1
        for i, xi in enumerate(x):
            self.dut.x[i].value = int(xi)
        yield RisingEdge(self.dut.clk)

        # Comparar con el modelo
        y_modelo = self.fir_peor_caso()
        y_obtenido = [int(y) for y in self.obtener_salidas()]
        self.assertEqual(y_modelo, y_obtenido[:LATENCIA])

    @cocotb.test()
    def test_estimulos_dirigidos(self):
        # Estímulo con valor fijo en cada toma
        x = [[1 << (WX - 1)] * N for _ in range(10)]
        self.dut.x_val.value = 1
        for i, xi in enumerate(x):
            self.dut.x[i].value = int(xi)
        yield RisingEdge(self.dut.clk)

        # Comparar con el modelo
        y_modelo = [[self.fir(xi) for xi in x] for _ in range(LATENCIA)]
        y_obtenido = [int(y) for y in self.obtener_salidas()]
        for i in range(LATENCIA):
            self.assertEqual(y_modelo[i], y_obtenido[:LATENCIA])

    @cocotb.test()
    def test_estimulos_aleatorios(self):
        # Estímulo con valores aleatorios en cada toma
        x = [[random.randint(0, 2 ** WX - 1) for _ in range(N)] for _ in range(10)]
        self.dut.x_val.value = 1
        for i, xi in enumerate(x):
            self.dut.x[i].value = int(xi)
        yield RisingEdge(self.dut.clk)

        # Comparar con el modelo
        y_modelo = [[self.fir(xi) for xi in x] for _ in range(LATENCIA)]
        y_obtenido = [int(y) for y in self.obtener_salidas()]
        for i in range(LATENCIA):
            self.assertEqual(y_modelo[i], y_obtenido[:LATENCIA])

    def obtener_salidas(self):
        yield RisingEdge(self.dut.clk)
        return [self.dut.y[i].value for i in range(WO)]

    def fir_peor_caso(self):
        c = self.get_coeficientes()
        x = self.get_peor_caso(k=0)  # Tomar la primera entrada
        return self.fir([x], c)

    def get_peor_caso(self, k):
        hi, lo = (1 << (WX - 1)) - 1, -(1 << (WX - 1))
        return [lo if v < 0 else hi for v in reversed(self.get_coeficientes())][k]

    def get_coeficientes(self):
        # Leer coeficientes desde fichero
        HEX = Path(__file__).parent / "rtl" / "fir_coef.hex"
        c = []
        for linea in Path(HEX).read_text().split():
            v = int(linea, 16)
            c.append(v - (1 << WC) if v >> (WC - 1) else v)
        return c

    def fir(self, xs, c=None):
        # Salidas para la secuencia xs
        c = self.get_coeficientes() if c is None else c
        linea = [0] * len(c)
        ys = []
        for x in xs:
            linea = [x] + linea[:-1]
            acc = sum(a * b for a, b in zip(c, linea))
            ys.append(self.satura((acc + (1 << (FRAC - 1))) >> FRAC, WO))
        return ys

    def satura(self, v, bits=WO):
        hi, lo = (1 << (bits - 1)) - 1, -(1 << (bits - 1))
        return max(lo, min(hi, v))

if __name__ == "__main__":
    unittest.main()
