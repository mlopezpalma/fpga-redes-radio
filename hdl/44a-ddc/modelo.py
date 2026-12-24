"""Modelo de referencia del DDC de 44a (bit a bit igual que rtl/ddc.v y rtl/ddc.vhd).

La cadena reutiliza los modelos de los diseños que instancia el HDL, por su ruta:
  43a-nco  -> seno y coseno de la fase (k+1)·FCW de la muestra k;
  mezclador: I = round(x·cos / 2^S), Q = round(-x·sen / 2^S), S = WX + 15 - WM (redondeo hacia +inf en el ½);
  29a-cic  -> ↓R con N etapas, WIN = WOUT = WM;
  26a-fir  -> compensador de NF tomas (Q1.17), salida saturada a WM bits; luego ↓2 (salidas 1, 3, 5…).
El compensador (1/|H_CIC| hasta 0,15 y cero desde 0,35 de la tasa fs/R, mínimos cuadrados ponderados) lo
diseña la función del modelo de 29b.
Uso: python modelo.py  -> escribe rtl/tabla_cuarto.hex (la del NCO, P = 12, A = 16) y rtl/ddc_comp.hex.
"""
import importlib.util
from pathlib import Path

AQUI = Path(__file__).resolve().parent
WX, WM = 12, 18          # bits del ADC y de I/Q en la cadena
R, NC = 16, 4            # CIC
NF = 21                  # tomas del compensador
WA = 36                  # bits de las sumas del FIR (wa_minimo de 26a)
BANDAS, PESO = (0.15, 0.35), 30
D = 2 * R                # diezmado total
S = WX + 15 - WM         # bits que tira el redondeo del mezclador


def _carga(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  AQUI.parent / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


NCO, CIC, FIR, POLI = (_carga(d) for d in ("43a-nco", "29a-cic", "26a-fir", "29b-polifasico"))
HEX = AQUI / "rtl" / "ddc_comp.hex"


def disena_comp(nf=NF, bandas=BANDAS, peso=PESO, r=R, nc=NC):
    return POLI.disena(n=nf, bandas=bandas, peso=peso, cic={"r": r, "n": nc, "m": 1})


COEF = FIR.lee_hex(HEX, 18) if HEX.exists() else None


def mezcla(xs, fcw, wx=WX, wm=WM):
    """(I, Q) enteros del mezclador para la secuencia xs del ADC."""
    s_, c_ = NCO.nco(fcw, len(xs))
    sh = wx + 15 - wm
    rnd = 1 << (sh - 1)
    mi = [(int(x) * int(c) + rnd) >> sh for x, c in zip(xs, c_)]
    mq = [(-int(x) * int(s) + rnd) >> sh for x, s in zip(xs, s_)]
    return mi, mq


def ddc(xs, fcw, wx=WX, wm=WM, r=R, nc=NC, coef=None, etapas=False):
    """Salidas (I, Q) del DDC; con etapas=True devuelve también lo que sale del mezclador y del CIC."""
    coef = COEF if coef is None else coef
    mi, mq = mezcla(xs, fcw, wx, wm)
    ci = CIC.cic(mi, r, nc, 1, wm, wm)
    cq = CIC.cic(mq, r, nc, 1, wm, wm)
    fi = FIR.fir(ci, coef, 17, wm)
    fq = FIR.fir(cq, coef, 17, wm)
    yi, yq = fi[1::2], fq[1::2]
    if etapas:
        return yi, yq, {"mi": mi, "mq": mq, "ci": ci, "cq": cq, "fi": fi, "fq": fq}
    return yi, yq


def fcw_de(f_d, fs, n=32):
    """Palabra de sintonía (sin signo, N bits) para la frecuencia con signo f_d."""
    return round(f_d / fs * (1 << n)) % (1 << n)


if __name__ == "__main__":
    t = NCO.tabla_cuarto(12, 16)
    (AQUI / "rtl" / "tabla_cuarto.hex").write_text("".join(f"{int(v):04x}\n" for v in t))
    c = disena_comp()
    FIR.escribe_hex(c, 18, HEX)
    print("coeficientes:", c)
    print("L1:", sum(abs(v) for v in c), "WA mínimo:", FIR.wa_minimo(c, WM))
