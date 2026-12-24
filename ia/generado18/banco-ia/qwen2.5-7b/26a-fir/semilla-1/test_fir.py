import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

@cocotb.test()
async def test_fir(dut):
    # Parámetros de la prueba
    N = 41
    WX = 16
    WC = 18
    FRAC = 17
    WA = 34
    WO = 16
    LATENCIA = 4
    
    # Generar reloj
    clock = Clock(dut.clk, 10, units="ns")
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst <= 1
    await ClockCycles(dut.clk, 5)
    dut.rst <= 0

    # Función para generar una secuencia de entrada
    def genera_entrada(n):
        return [1 if i == n else -1 for i in range(N)]

    # Estimulación y verificación
    for ciclo in range(2 * N + LATENCIA):
        if ciclo < N:
            dut.x <= 0
            dut.x_val <= 0
        else:
            x = genera_entrada(ciclo - N)
            dut.x <= x[0]
            dut.x_val <= 1
        
        await RisingEdge(dut.clk)

        # Verificación de la salida
        if ciclo >= LATENCIA:
            esperado = fir([x[i] for i in range(N)])[ciclo - LATENCIA]
            obtenido = int(dut.y)
            assert esperado == obtenido, f"Falló en ciclo {ciclo}: Esperado={esperado:0{WO}b}, Obtenido={obtenido:0{WO}b}"

    print("Prueba exitosa")
