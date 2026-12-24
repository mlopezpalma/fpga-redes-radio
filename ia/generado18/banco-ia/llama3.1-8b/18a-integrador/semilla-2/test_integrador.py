import pytest
from cocotb import test, trigger, threads
from cocotb.result import TestFailure
from model import integrador as ref_integrador

@pytest.mark.parametrize("rst", [True, False])
def test_integrador_rst(cbd):
    yield from test_integrador_int(rst=rst)

@pytest.mark.parametrize("x_val, resta", [(False, 0), (True, 0), (False, 1), (True, 1)])
def test_integrador_limites(cbd, x_val, resta):
    yield from test_integrador_int(x_val=x_val, resta=resta)

@pytest.mark.parametrize("x_val, resta", [(True, False), (True, True)])
def test_integrador_saturacion(cbd, x_val, resta):
    yield from test_integrador_int(x_val=x_val, resta=resta)

@pytest.mark.parametrize("seed", range(10))
def test_integrador_random(cbd, seed):
    yield from test_integrador_int(seed=seed)

async def test_integrador_int(cbd, W=16, A=20):
    # Generar el reloj del puerto clk
    clk = Clock(cbd.clk, 10, units="ns")
    await RisingEdge(cbd.clk)
    
    # Aplicar el reset
    cbd.rst.value = 1
    await RisingEdge(cbd.clk)
    cbd.rst.value = 0
    
    # Estimulos dirigidos (casos límite)
    entradas = [
        (True, False, 0, -(2**(W-1))),
        (False, True, 0, 2**(W-1)),
        (False, False, 0, -2**(W-1)+1),
        (False, False, 0, 2**(W-1)-1)
    ]
    
    # Estimulos aleatorios con semilla fija
    import random
    seed = 1234  # Semilla fija para reproducibilidad
    random.seed(seed)
    entradas_random = [
        (False, bool(random.getrandbits(1)), random.randint(0, 1), random.randint(-(2**(W-1)+1), 2**(W-1)-1)) 
            for _ in range(100)  # Número de ciclos aleatorios
    ]
    
    entradas += entradas_random
    
    # Comparar cada salida con el modelo, bit a bit y ciclo a ciclo según la latencia
    ref_salidas = ref_integrador(entradas)
    salidas = []
    for i in range(len(ref_salidas)):
        if i >= 1:  # Latencia de 1 ciclo
            assert (ref_salidas[i][0] == salidas[-1][0]) and (ref_salidas[i][1] == salidas[-1][1])
        y, sat = await cbd.integrador.y.read()
        sat_val = await cbd.integrador.sat.read()
        salidas.append((y, sat_val))
    
    # Si una salida no coincide, la prueba debe fallar con un assert que diga el ciclo, el valor esperado y el obtenido
    for i in range(len(ref_salidas)):
        if (ref_salidas[i][0] != salidas[i][0]) or (ref_salidas[i][1] != salidas[i][1]):
            raise TestFailure(f"Fallo en ciclo {i}: esperaba ({ref_salidas[i][0]}, {ref_salidas[i][1]}), obtuvo ({salidas[i][0]}, {salidas[i][1]})")
    
    # Si llegamos aquí, la prueba ha sido exitosa
