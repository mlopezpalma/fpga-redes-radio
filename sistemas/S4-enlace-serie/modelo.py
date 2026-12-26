"""Modelo de S4: el codificador y el decodificador de 36a, el corte del deserializador y el alineador de 36b."""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "comun"))
import modelos  # noqa: E402

C8B = modelos.carga("36a-8b10b")
ALI = modelos.carga("36b-alineador")
K28_5 = 0xBC


def trama(n, semilla):
    """Palabras del DMA (byte | K << 8): cuatro K.28.5 y n bytes al azar con una K.28.5 cada 50."""
    rng = random.Random(semilla)
    ws = [(K28_5, 1)] * 4
    for k in range(n):
        ws.append((K28_5, 1) if k % 50 == 49 else (rng.randrange(256), 0))
    return [b | (kk << 8) for b, kk in ws]


def _alineados(palabras, desfase):
    simbolos = [s for s, _ in C8B.codifica_flujo([(w & 0xFF, (w >> 8) & 1) for w in palabras])]
    return ALI.alinea(ALI.desserializa(simbolos, desfase))


def cadena(palabras, desfase):
    """Lo que vuelve a la DDR: byte | K << 8 | err_cod << 9 | err_disp << 10 por cada símbolo que entra."""
    sal = [s for s, _, _, _ in _alineados(palabras, desfase)]
    return [b | k << 8 | ec << 9 | ed << 10 for b, k, ec, ed in C8B.decodifica_flujo(sal)]


def desfase(palabras, desfase):
    """El desfase que fija el alineador (ESTADO.DESFASE al final)."""
    return _alineados(palabras, desfase)[-1][3]
