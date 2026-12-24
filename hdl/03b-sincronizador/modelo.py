"""Modelo de referencia de sincronizador (bit a bit igual que rtl/sincronizador.v).

Simula los registros de los dos dominios flanco a flanco. Los flancos de clk (A) y de clk_b (B) se ordenan por su
instante en picosegundos, enteros: los periodos y el desfase del banco se eligen para que nunca coincidan, porque
en un flanco simultáneo el orden de A y B no estaría definido (y en el silicio, sería metaestabilidad).
"""
N, D = 2, 8
TA, TB, DESFASE_B = 10_000, 7_300, 1_150    # ps: periodos de clk y clk_b, y desfase del primer flanco de clk_b


def flancos(n_a, ta=TA, tb=TB, desfase=DESFASE_B):
    """Lista ordenada de (instante, 'a' | 'b') con los n_a primeros flancos de A y los de B que caen entre ellos."""
    ev = [(k * ta, "a") for k in range(n_a)]
    t = desfase
    while t < n_a * ta:
        ev.append((t, "b"))
        t += tb
    ev.sort()
    assert all(x[0] != y[0] for x, y in zip(ev, ev[1:])), "dos flancos a la vez"
    return ev


def simula(entradas, rst_b, ta=TA, tb=TB, desfase=DESFASE_B, n=N):
    """entradas[k] = (rst, nivel, pulso, envia, dato) que ve el flanco k de A; rst_b[j], el flanco j de B.
    Devuelve (salidas_a, salidas_b): ocupado_a tras cada flanco de A; (nivel, pulso, valido, dato, t) tras cada
    flanco de B. dato es None hasta el primer envío (el registro no tiene reset)."""
    m = (1 << n) - 1
    A = dict(nivel_r=0, conm=0, pet=0, dato_r=None, s_rec=0)
    B = dict(s_niv=0, s_conm=0, s_pet=0, conm_ant=0, pet_ant=0, rec=0, valido=0, dato=None)
    alto = 1 << (n - 1)
    sal_a, sal_b, ka, kb = [], [], 0, 0

    def ocupado():
        return A["pet"] ^ bool(A["s_rec"] & alto)

    for t, dom in flancos(len(entradas), ta, tb, desfase):
        if dom == "a":
            rst, nivel, pulso, envia, dato = entradas[ka]
            nA = dict(A, nivel_r=nivel)
            if rst:
                nA.update(conm=0, pet=0, s_rec=0)
            else:
                nA["conm"] = A["conm"] ^ pulso
                nA["s_rec"] = ((A["s_rec"] << 1) | B["rec"]) & m
                if envia and not ocupado():
                    nA["dato_r"] = dato
                    nA["pet"] = A["pet"] ^ 1
            A = nA
            sal_a.append(int(ocupado()))
            ka += 1
        else:
            nB = dict(B)
            if kb < len(rst_b) and rst_b[kb]:
                nB.update(s_niv=0, s_conm=0, s_pet=0, conm_ant=0, pet_ant=0, rec=0, valido=0)
            else:
                pet_s = int(bool(B["s_pet"] & alto))
                nB["s_niv"] = ((B["s_niv"] << 1) | A["nivel_r"]) & m
                nB["s_conm"] = ((B["s_conm"] << 1) | A["conm"]) & m
                nB["s_pet"] = ((B["s_pet"] << 1) | A["pet"]) & m
                nB["conm_ant"] = int(bool(B["s_conm"] & alto))
                nB["pet_ant"] = pet_s
                nB["valido"] = pet_s ^ B["pet_ant"]
                if nB["valido"]:
                    nB["dato"] = A["dato_r"]
                nB["rec"] = pet_s
            B = nB
            sal_b.append((int(bool(B["s_niv"] & alto)), int(bool(B["s_conm"] & alto)) ^ B["conm_ant"],
                          B["valido"], B["dato"], t))
            kb += 1
    return sal_a, sal_b
