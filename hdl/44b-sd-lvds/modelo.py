"""Modelo de referencia del ADC sigma-delta con comparador LVDS de 44b (bit a bit igual que rtl/sd_lvds.v).

Parte digital (la que se compara bit a bit): los bits b[n] del biestable, leídos como ±1, entran en el CIC de
29a (WIN = 2) por su ruta; la salida son los WOUT bits altos.
Parte analógica (el entorno del banco, en coma flotante): el nodo RC sigue a la patilla,
    v[n+1] = a·v[n] + (1 - a)·VO·b[n+1],  a = exp(-T/RC),   b[n+1] = [v_in(n) > v[n]],
y el comparador ideal decide en cada flanco. Uso: python modelo.py  -> imprime B y la escala.
"""
import importlib.util
import math
from pathlib import Path

R, N, WOUT = 256, 3, 16
VO = 3.3                 # tensión de la patilla de realimentación (VCCIO), V
T_RC = 0.01              # T/RC: reloj de 100 MHz y RC = 1 µs


def _cic():
    ruta = Path(__file__).resolve().parents[1] / "29a-cic" / "modelo.py"
    spec = importlib.util.spec_from_file_location("modelo_29a_sd", ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


CIC = _cic()
B = CIC.bits(R, N, 1, 2)
ESCALA = (R ** N) >> (B - WOUT)          # salida para una densidad de unos del 100 %


def salida(bits, r=R, n=N, wout=WOUT):
    """Muestras del CIC para la secuencia de bits (0/1) que sale del biestable tras el reset."""
    return CIC.cic([1 if b else -1 for b in bits], r, n, 1, 2, wout)


def tension(y, r=R, n=N, wout=WOUT, vo=VO):
    """Tensión de entrada que corresponde a una salida: v = VO·(1 + y/ESCALA)/2."""
    esc = (r ** n) >> (CIC.bits(r, n, 1, 2) - wout)
    return vo * (1 + y / esc) / 2


def tension_esperada(v_in, t_rc=T_RC, vo=VO):
    """Lo que lee el ADC: el rizado asimétrico del RC desplaza la media, v_in + (T/RC)·(VO/2 - v_in)."""
    return v_in + t_rc * (vo / 2 - v_in)


class Bucle:
    """El RC y el comparador: avanza un periodo de reloj con el bit que hay en la patilla."""

    def __init__(self, t_rc=T_RC, vo=VO, v0=0.0, offset=0.0):
        self.a, self.vo, self.v, self.offset = math.exp(-t_rc), vo, v0, offset

    def decide(self, v_in):
        return int(v_in + self.offset > self.v)

    def avanza(self, b):
        self.v = self.a * self.v + (1 - self.a) * self.vo * b


def modula(v_in, n, t_rc=T_RC, vo=VO, v0=0.0):
    """Bits del bucle completo para la entrada v_in (escalar o función de n)."""
    bu, bits = Bucle(t_rc, vo, v0), []
    for k in range(n):
        vi = v_in(k) if callable(v_in) else v_in
        b = bu.decide(vi)
        bits.append(b)
        bu.avanza(b)
    return bits


if __name__ == "__main__":
    print("B =", B, " escala =", ESCALA)
