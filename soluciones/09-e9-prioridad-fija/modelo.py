"""Modelo del árbitro de prioridad fija (ejercicio 9.9)."""


class Prioridad:
    def __init__(self, N=4):
        self.N, self.gnt = N, 0

    def paso(self, req, rst=0):
        self.gnt = 0 if rst else req & -req
        return self.gnt
