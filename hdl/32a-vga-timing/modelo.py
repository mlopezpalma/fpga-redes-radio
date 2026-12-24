"""Modelo de la temporización de vídeo (igual ciclo a ciclo que rtl/vga_timing.v)."""
MODOS = {   # (activa, pórtico delantero, sincronismo, pórtico trasero), polaridad, MHz
    "640x480@60": dict(H=(640, 16, 96, 48), V=(480, 10, 2, 33), H_POL=0, V_POL=0, mhz=25.175),
    "800x600@60": dict(H=(800, 40, 128, 88), V=(600, 1, 4, 23), H_POL=1, V_POL=1, mhz=40.0),
    "1280x720@60": dict(H=(1280, 110, 40, 220), V=(720, 5, 5, 20), H_POL=1, V_POL=1, mhz=74.25),
    "1920x1080@60": dict(H=(1920, 88, 44, 148), V=(1080, 4, 5, 36), H_POL=1, V_POL=1, mhz=148.5),
}


def parametros(modo):
    m = MODOS[modo]
    (ha, hf, hs, hb), (va, vf, vs, vb) = m["H"], m["V"]
    return dict(H_ACT=ha, H_FP=hf, H_SYNC=hs, H_BP=hb, V_ACT=va, V_FP=vf, V_SYNC=vs, V_BP=vb,
                H_POL=m["H_POL"], V_POL=m["V_POL"])


def salidas(n, H_ACT=640, H_FP=16, H_SYNC=96, H_BP=48, V_ACT=480, V_FP=10, V_SYNC=2, V_BP=33,
            H_POL=0, V_POL=0):
    """Las n primeras salidas (hsync, vsync, de, x, y) tras soltar el reset.
    La salida k es la de los contadores en el ciclo k - 1 (un registro)."""
    ht = H_ACT + H_FP + H_SYNC + H_BP
    vt = V_ACT + V_FP + V_SYNC + V_BP
    out = [(1 - H_POL, 1 - V_POL, 0, 0, 0)]       # la del reset
    for k in range(n - 1):
        h, v = k % ht, (k // ht) % vt
        hs = H_POL if H_ACT + H_FP <= h < H_ACT + H_FP + H_SYNC else 1 - H_POL
        vs = V_POL if V_ACT + V_FP <= v < V_ACT + V_FP + V_SYNC else 1 - V_POL
        out.append((hs, vs, int(h < H_ACT and v < V_ACT), h, v))
    return out
