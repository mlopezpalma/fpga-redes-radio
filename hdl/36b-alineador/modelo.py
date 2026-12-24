"""Modelo del alineador de comas 36b (bit a bit igual que rtl/alineador.v).

Entran palabras de 10 bits de un deserializador con un desfase desconocido: el bit 9 de cada palabra llegó
primero. El alineador junta la palabra anterior y la actual (20 bits), busca la coma de 7 bits 0011111 o
1100000 en los 10 desfases posibles y, cuando la encuentra, fija el desfase y saca los símbolos alineados.
"""
COMAS = (0b0011111, 0b1100000)
LATENCIA = 1


def candidato(prev, ent, o):
    """Símbolo que empieza o bits después del principio de prev (o = 0 … 9)."""
    w = (prev << 10) | ent
    return (w >> (10 - o)) & 0x3FF


def alinea(palabras):
    """Lista de salidas (sal, coma, bloqueado, desfase) tras cada palabra válida (ent_val = 1); sin palabra,
    el diseño mantiene su estado y sus salidas. Estado inicial tras el reset: todo a cero."""
    prev, desfase, bloq = 0, 0, 0
    r = []
    for ent in palabras:
        hallado = [o for o in range(10) if (candidato(prev, ent, o) >> 3) in COMAS]
        coma = 1 if hallado else 0
        if hallado:
            desfase, bloq = hallado[0], 1
        r.append((candidato(prev, ent, desfase), coma, bloq, desfase))
        prev = ent
    return r


def desserializa(simbolos, corrimiento):
    """Flujo de bits de los símbolos (bit 9 primero) cortado en palabras de 10 con «corrimiento» bits de
    basura delante: lo que entrega un deserializador sin alinear."""
    bits = [0] * corrimiento
    for s in simbolos:
        bits += [(s >> (9 - i)) & 1 for i in range(10)]
    return [int("".join(map(str, bits[i:i + 10])), 2) for i in range(0, len(bits) - 9, 10)]
