"""Modelo de la solución 54.9: SO-CFAR, el CFAR de 60a con Z = 2·min(Zi, Zd).

Reutiliza el modelo de hdl/60a-cfar (referencias, máscara, espectros de ruido) por su ruta.
"""
import importlib.util
import sys
from pathlib import Path

sys.dont_write_bytecode = True
_spec = importlib.util.spec_from_file_location(
    "modelo_60a", Path(__file__).resolve().parents[2] / "hdl" / "60a-cfar" / "modelo.py")
A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(A)
N, H, G, FT, TQ, KMIN, KMAX = A.N, A.H, A.G, A.FT, A.TQ, A.KMIN, A.KMAX
mascara, espectro_ruido = A.mascara, A.espectro_ruido


def cfar_so(S, tq=TQ):
    """det[k] para k = KMIN…KMAX con Z = 2·min(suma izquierda, suma derecha)."""
    S = [int(v) for v in S]
    det = []
    for k in range(KMIN, KMAX + 1):
        r = A.referencias(k)
        zi, zd = sum(S[i] for i in r[:H]), sum(S[i] for i in r[H:])
        det.append(int((S[k] << FT) > tq * 2 * min(zi, zd)))
    return det
