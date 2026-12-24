"""Modelo del ejercicio 39.9 (bit a bit igual que rtl/ddc1.v): el DDC de 44a con una entrada de un bit.
mi = ±4·cos, mq = ∓4·sen (sin redondeo: no hay producto); el resto, los modelos de 29a y 26a por su ruta.
Uso: python modelo.py  -> copia en rtl/ la tabla del NCO y los coeficientes del compensador de 44a."""
import importlib.util
import shutil
from pathlib import Path

AQUI = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("modelo_44a_e9", AQUI.parents[1] / "hdl" / "44a-ddc" / "modelo.py")
DDC = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(DDC)
D = DDC.D


def ddc1(bits, fcw, wm=18):
    s_, c_ = DDC.NCO.nco(fcw, len(bits))
    mi = [(4 * int(c)) if b else -(4 * int(c)) for b, c in zip(bits, c_)]
    mq = [-(4 * int(s)) if b else (4 * int(s)) for b, s in zip(bits, s_)]
    ci = DDC.CIC.cic(mi, DDC.R, DDC.NC, 1, wm, wm)
    cq = DDC.CIC.cic(mq, DDC.R, DDC.NC, 1, wm, wm)
    return DDC.FIR.fir(ci, DDC.COEF, 17, wm)[1::2], DDC.FIR.fir(cq, DDC.COEF, 17, wm)[1::2]


if __name__ == "__main__":
    for f in ("tabla_cuarto.hex", "ddc_comp.hex"):
        shutil.copy(AQUI.parents[1] / "hdl" / "44a-ddc" / "rtl" / f, AQUI / "rtl" / f)
