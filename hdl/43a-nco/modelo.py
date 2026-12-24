"""Modelo de referencia del NCO (bit a bit igual que rtl/nco.v y rtl/nco.vhd)."""
import numpy as np

LATENCIA = 4   # ciclos desde que la fase entra en el acumulador hasta la salida


def tabla_cuarto(P=12, A=16):
    """Un cuarto de onda con desplazamiento de media muestra: sen(π/2·(k+½)/2^(P-2))."""
    m = 1 << (P - 2)
    k = np.arange(m)
    return np.round((2 ** (A - 1) - 1) * np.sin(np.pi / 2 * (k + 0.5) / m)).astype(np.int64)


def nco(fcw, n_muestras, N=32, P=12, A=16):
    """Devuelve (seno, coseno) de las n primeras salidas tras el reset."""
    t = tabla_cuarto(P, A)
    m = P - 2
    fase = (np.arange(1, n_muestras + 1, dtype=object) * fcw) % (1 << N)
    def una(ps):
        cuad, idx = ps >> m, ps & ((1 << m) - 1)
        if cuad & 1:
            idx = (1 << m) - 1 - idx
        v = int(t[idx])
        return -v if cuad & 2 else v
    ps = [int(f) >> (N - P) for f in fase]
    s = np.array([una(p) for p in ps])
    c = np.array([una((p + (1 << m)) % (1 << P)) for p in ps])
    return s, c


if __name__ == "__main__":
    from pathlib import Path
    import sys
    P = int(sys.argv[1]) if len(sys.argv) > 1 else 12
    A = int(sys.argv[2]) if len(sys.argv) > 2 else 16
    t = tabla_cuarto(P, A)
    ancho = (A - 1 + 3) // 4
    (Path(__file__).parent / "rtl" / "tabla_cuarto.hex").write_text("".join(f"{v:0{ancho}x}\n" for v in t))
