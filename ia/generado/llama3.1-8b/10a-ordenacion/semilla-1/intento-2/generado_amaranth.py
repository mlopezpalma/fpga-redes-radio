# importamos lo necesario para trabajar con Amaranth
from amaranth import Module, Signal
from amaranth.back import verilog
from amaranth import synthesis

# Creamos un módulo de ordenación con 8 entradas y 8 salidas
class Ordenacion(Module):
    def __init__(self, n=8, w=8):
        self.n = n
        self.w = w
        # Definimos los pines del módulo
        self.ent_val = Signal()
        self.ent = [Signal(w) for _ in range(n)]
        self.sal_val = Signal()
        self.sal = [Signal(w) for _ in range(n)]

        # Creamos el reloj y la señal de reset
        self.clk = Signal()
        self.rst = Signal()

        # Definimos las capas de comparación según la red Batcher
        self.comparadores = self.capas_batcher(n, w)

    @staticmethod
    def capas_batcher(n, w):
        if n == 1:
            return []
        else:
            # Creamos una capa de comparación con registro detrás
            comparador = Module()
            with comparador:
                ent_val = Signal()
                ent = [Signal(w) for _ in range(n)]
                sal_val = Signal()
                sal = [Signal(w) for _ in range(n)]

                # Comparadores por ciclo
                igualdad = [ent[i] == ent[j] for i, j in enumerate(range(1, n))]
                mayor = [ent[j] > ent[i] for i, j in enumerate(range(1, n))]

                # Registro detrás de cada comparador
                sal_val_reg = Signal()
                sal_reg = [Signal(w) for _ in range(n)]

                # Comportamiento en función de la igualdad y el mayor
                with comparador:
                    @synthesis.infer_clock_domain(clk=comparador.clk)
                    async def behavior(d):
                        if d.rst.value:
                            d.sal_val_reg.value = 0
                            [d.sal_reg[i].value for i in range(n)].value = 0

                        elif ent_val.value and not any(igualdad):
                            # Si no hay igualdad, el mayor sale primero
                            for i in range(n):
                                if mayor[i]:
                                    d.sal_reg[i].value = 1 << (i * w)
                                    break
                            else:
                                # Si todos son iguales, el primero sale
                                d.sal_reg[0].value = 1 << (0 * w)

                        elif ent_val.value and any(igualdad):
                            # Si hay igualdad, los mayores salen en orden
                            for i in range(n - 1):
                                if mayor[i]:
                                    d.sal_reg[i].value = 1 << (i * w)
                                    break

                        else:
                            # Si no hay entrada válida, el registro se mantiene
                            [d.sal_reg[i].value for i in range(n)].value = [
                                s.value for s in d.sal_reg]

                    @synthesis.infer_clock_domain(clk=comparador.clk)
                    async def behavior_sal(d):
                        if ent_val.value:
                            # Si hay entrada válida, el registro se actualiza
                            [d.sal[i].value for i in range(n)].value = [
                                s.value >> (i * w) & ((1 << w) - 1)
                                for s in d.sal_reg]
                            d.sal_val.value = any(d.ent)

                        else:
                            # Si no hay entrada válida, el registro se mantiene
                            [d.sal[i].value for i in range(n)].value = [
                                s.value >> (i * w) & ((1 << w) - 1)
                                for s in d.sal_reg]

            return comparador

    def elaborate(self, platform):
        # Creamos el módulo de ordenación
        m = self

        # Definimos la señal de reloj y reset
        clk = Signal()
        rst = Signal()

        # Creamos las capas de comparación según la red Batcher
        comparadores = self.comparadores

        # Comportamiento del módulo
        with m:
            # Señales de reloj y reset
            m.clk = clk
            m.rst = rst

            # Pines de entrada y salida
            m.ent_val = m.submodules.comparadores.ent_val
            m.ent = [m.submodules.comparadores.ent[i] for i in range(self.n)]
            m.sal_val = m.submodules.comparadores.sal_val
            m.sal = [m.submodules.comparadores.sal[i] for i in range(self.n)]

            # Creamos las capas de comparación según la red Batcher
            for c, cmp in enumerate(comparadores):
                self.submodules[c] = cmp

            # Comportamiento en función de la señal de reloj y reset
            @synthesis.infer_clock_domain(clk=m.clk)
            async def behavior(d):
                if d.rst.value:
                    [d.submodules[c].rst.value for c in range(len(comparadores))].value = 1

                elif not d.ent_val.value:
                    # Si no hay entrada válida, las salidas se mantienen
                    [s.value for s in d.sal].value = [0] * self.n

                else:
                    # Si hay entrada válida, las capas de comparación se actualizan
                    [d.submodules[c].ent_val.value for c in range(len(comparadores))].value = 1
                    [d.submodules[c].ent[i].value for i, c in enumerate(range(len(comparadores)))].value = [
                        e >> (i * self.w) & ((1 << self.w) - 1)
                        for e in d.ent]

            # Comportamiento en función de la señal de reloj y reset
            @synthesis.infer_clock_domain(clk=m.clk)
            async def behavior_sal(d):
                if not d.ent_val.value:
                    # Si no hay entrada válida, las salidas se mantienen
                    [s.value for s in d.sal].value = [0] * self.n

                else:
                    # Si hay entrada válida, las salidas se actualizan
                    [d.submodules[c].sal_val.value for c in range(len(comparadores))].value = 1
                    [d.submodules[c].sal[i].value for i, c in enumerate(range(len(comparadores)))].value = [
                        s >> (i * self.w) & ((1 << self.w) - 1)
                        for s in d.sal]

        return m

# Creamos el módulo de ordenación
ordenacion = Ordenacion(n=8, w=8)

# Generamos el Verilog del módulo de ordenación
verilog.convert(ordenacion, name="ordenacion").write("rtl/ordenacion.v")
