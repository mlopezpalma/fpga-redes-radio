"""Modelo del alineador con confirmación (solución del ejercicio 9 del capítulo 36).

Como hdl/36b-alineador, pero, una vez bloqueado, solo cambia de desfase si ve dos comas seguidas en el mismo
desfase nuevo (sin otra coma entre ellas). Una coma en el desfase actual borra la candidata.
"""
import importlib.util
from pathlib import Path

_s = importlib.util.spec_from_file_location("modelo_36b", Path(__file__).resolve().parents[2] / "hdl" /
                                            "36b-alineador" / "modelo.py")
B = importlib.util.module_from_spec(_s)
_s.loader.exec_module(B)
COMAS, candidato, desserializa = B.COMAS, B.candidato, B.desserializa


def alinea(palabras):
    """(sal, coma, bloqueado, desfase) tras cada palabra válida."""
    prev, desfase, bloq, pend, pend_val = 0, 0, 0, 0, 0
    r = []
    for ent in palabras:
        h = [o for o in range(10) if (candidato(prev, ent, o) >> 3) in COMAS]
        coma = 1 if h else 0
        if h:
            o = h[0]
            if not bloq or o == desfase:
                desfase, bloq, pend_val = o, 1, 0
            elif pend_val and o == pend:
                desfase, pend_val = o, 0
            else:
                pend, pend_val = o, 1
        r.append((candidato(prev, ent, desfase), coma, bloq, desfase))
        prev = ent
    return r
