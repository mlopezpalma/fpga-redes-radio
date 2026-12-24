"""Modelo de referencia de 21a-pwm-axil, ciclo a ciclo y bit a bit.

Los registros salen de registros.yaml (la misma descripción que usa genera.py);
el núcleo se modela a mano. flanco() avanza un ciclo de reloj: con los valores
de antes del flanco calcula el núcleo, aplica la escritura que se confirma en ese
flanco (si la hay) y pone a 1 los w1c que pide el núcleo, que ganan al borrado.
Enteros de Python; nada de coma flotante.
"""
from pathlib import Path

import genera

OKAY, SLVERR = 0, 2
MAPA = genera.lee(Path(__file__).resolve().parent / "registros.yaml")
ID = MAPA["registros"][0]["campos"][0]["reset"]
W = 16
CICLOS_ESCRITURA = 3   # maestro que nunca espera: AW y W, escritura, B
CICLOS_LECTURA = 2     # AR, R


def mascara_bytes(strb):
    return sum(0xFF << (8 * i) for i in range(4) if strb >> i & 1)


class Registros:
    """El banco de registros de pwm_regs.v, generado desde el YAML."""

    def __init__(self, mapa=MAPA):
        self.mapa = mapa
        self.por_indice = {r["desp"] // 4: r for r in mapa["registros"]}
        self.v = {}                       # (registro, campo) -> valor
        for r in mapa["registros"]:
            for c in r["campos"]:
                if c["acceso"] in ("rw", "w1c"):
                    self.v[(r["nombre"], c["nombre"])] = c["reset"]
        self.ro = {}                      # valores que da el núcleo

    def campo(self, reg, campo="VALOR"):
        return self.v[(reg, campo)]

    def lee(self, indice):
        r = self.por_indice.get(indice)
        if r is None:
            return 0, SLVERR
        x = 0
        for c in r["campos"]:
            if c["acceso"] == "const":
                val = c["reset"]
            elif c["acceso"] == "ro":
                val = self.ro[(r["nombre"], c["nombre"])]
            else:
                val = self.v[(r["nombre"], c["nombre"])]
            x |= val << c["lsb"]
        return x, OKAY

    def escribe(self, indice, dato, strb=0xF):
        """Aplica una escritura confirmada; devuelve BRESP."""
        r = self.por_indice.get(indice)
        if r is None:
            return SLVERR
        m = mascara_bytes(strb)
        for c in r["campos"]:
            k, cm = (r["nombre"], c["nombre"]), (1 << c["ancho"]) - 1
            mc = (m >> c["lsb"]) & cm
            dc = (dato >> c["lsb"]) & cm
            if c["acceso"] == "rw":
                self.v[k] = (self.v[k] & ~mc | dc & mc) & cm
            elif c["acceso"] == "w1c":
                self.v[k] &= ~(dc & mc) & cm
        return OKAY


class Periferico:
    """pwm_axil entero: registros, núcleo e irq."""

    def __init__(self):
        self.reset()

    def reset(self):
        self.regs = Registros()
        self.p = 0
        self.cuenta = 0
        self.pwm = 0
        self.regs.ro[("CUENTA", "VALOR")] = 0

    # señales combinacionales de antes del flanco
    def paso(self):
        r = self.regs
        return r.campo("CTRL", "EN") and self.p == r.campo("CTRL", "PRESC")

    def fin_set(self):
        return self.paso() and self.cuenta == self.regs.campo("PERIODO")

    def irq(self):
        r = self.regs
        return int(bool(r.campo("CTRL", "IRQ_EN") and r.campo("ESTADO", "FIN")))

    def lee(self, indice):
        return self.regs.lee(indice)

    def flanco(self, escritura=None):
        """Un flanco. escritura = (índice, dato, strb) si se confirma en él.

        Devuelve BRESP de la escritura, o None.
        """
        r = self.regs
        en = r.campo("CTRL", "EN")
        paso, fin = self.paso(), self.fin_set()
        cmps = [r.campo(f"CMP{i}") for i in range(4)]
        # núcleo, con los valores de antes del flanco
        pol = r.campo("CTRL", "POL")                 # 21-e10
        if not en:
            p, cuenta, pwm = 0, 0, pol
        else:
            p = 0 if paso else (self.p + 1) & 0xFF
            cuenta = self.cuenta
            if paso:
                cuenta = 0 if fin else (self.cuenta + 1) & ((1 << W) - 1)
            pwm = pol ^ sum(1 << i for i in range(4) if self.cuenta < cmps[i])
        # registros: la escritura, y luego el w1c que pone el núcleo
        resp = None
        if escritura is not None:
            resp = r.escribe(*escritura)
        if fin:
            r.v[("ESTADO", "FIN")] = 1
        self.p, self.cuenta, self.pwm = p, cuenta, pwm
        r.ro[("CUENTA", "VALOR")] = cuenta
        return resp


# ---------------------------------------------------------------- fórmulas
def frecuencia_pwm(f_reloj, presc, periodo):
    """f = f_reloj / ((PRESC+1)(PERIODO+1)): la ecuación del capítulo."""
    return f_reloj / ((presc + 1) * (periodo + 1))


def ciclo_de_trabajo(cmp, periodo):
    """Fracción de ciclos a 1: min(CMP, PERIODO+1)/(PERIODO+1)."""
    return min(cmp, periodo + 1) / (periodo + 1)
