"""Modelo de referencia del árbitro de turno rotatorio (bit a bit igual que rtl/arbitro.v y rtl/arbitro.vhd).

También define los mutantes del capítulo 9 (los mismos que formal/mutantes.py aplica al Verilog) y la
cobertura funcional que recoge el banco.
"""


class Arbitro:
    """Un flanco de reloj por llamada a paso(): devuelve gnt (entero de N bits) tras el flanco."""

    def __init__(self, N=4, mutante=None):
        self.N, self.mutante = N, mutante
        self.reset()

    def reset(self):
        self.ptr, self.gnt, self.racha = 0, 0, 0

    def paso(self, req, rst=0):
        N = self.N
        if rst:
            self.reset()
            return self.gnt
        orden = [(self.ptr + k) % N for k in range(N)]
        idx = next((j for j in orden if (req >> j) & 1), None)
        # m4: fallo sembrado que solo aparece tras K4 ciclos seguidos con todas las peticiones
        todas = req == (1 << N) - 1
        self.racha = min(self.racha + 1, 7) if todas else 0
        if idx is None:
            self.gnt = self.gnt if self.mutante == "m2" else 0
            return self.gnt
        if self.mutante == "m3" and todas and self.ptr == N - 1:
            idx = 0                                   # m3: salta a N-1 en un caso concreto
        self.gnt = 1 << idx
        if self.mutante == "m1":
            self.ptr = idx                            # m1: olvida el +1 (inanición)
        elif self.mutante == "m4" and self.racha >= K4:
            self.ptr = self.ptr                       # m4: el puntero se congela
        else:
            self.ptr = 0 if idx == N - 1 else idx + 1
        return self.gnt


K4 = 4   # ciclos seguidos con todas las peticiones que dispara el mutante m4


def espera_maxima(N=4):
    """Cota de la equidad: con la petición mantenida, como mucho N-1 flancos sin servicio."""
    return N - 1


class Cobertura:
    """Cobertura funcional: dos grupos de casillas (bins).
    - cruce: patrón de peticiones (2^N) × último servido (N) = N·2^N casillas;
    - espera: para cada peticionario, cuántos flancos lleva esperando (0..N-1) al ser servido = N·N casillas."""

    def __init__(self, N=4):
        self.N = N
        self.cruce = set()
        self.espera = set()
        self.historia = []          # (ciclo, fracción cubierta del cruce, de la espera)
        self.ultimo = 0
        self.esperando = [0] * N
        self.histograma = [0] * (N + 1)   # flancos de espera al ser servido (el último, N o más)

    def muestra(self, req, gnt):
        N = self.N
        self.cruce.add((req, self.ultimo))
        for i in range(N):
            if (gnt >> i) & 1:
                self.espera.add((i, min(self.esperando[i], N - 1)))
                self.histograma[min(self.esperando[i], N)] += 1
                self.esperando[i] = 0
            elif (req >> i) & 1:
                self.esperando[i] += 1
            else:
                self.esperando[i] = 0
        if gnt:
            self.ultimo = gnt.bit_length() - 1
        self.historia.append((len(self.historia) + 1, len(self.cruce) / (N << N), len(self.espera) / N ** 2))
