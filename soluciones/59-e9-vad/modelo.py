"""Modelo del detector de actividad de voz del ejercicio 53.9 (bit a bit igual que rtl/vad.v).

Por trama: S = Σ L[b] de las 16 bandas de 59a; activa si S > UMBRAL. voz = activa o quedan tramas de
colgado; el colgado vuelve a H con cada trama activa y baja de uno en uno.
"""
UMBRAL, H = 550, 4


def vad(tramas, umbral=UMBRAL, h=H):
    """tramas: lista de 16 energías por trama → lista de (voz, S)."""
    cnt, out = 0, []
    for t in tramas:
        s = sum(int(v) for v in t)
        act = s > umbral
        out.append((int(act or cnt != 0), s))
        cnt = h if act else max(cnt - 1, 0)
    return out
