from cocotb import TestFactory, clock, reset, RisingEdge, FallingEdge
from random import randint
from test_pid import PID

class PIDModel(PID):
    def __init__(self, **kw):
        super().__init__(**kw)
        self._reset()

    def _reset(self):
        self.med_ant = self.acc = self.dfil = 0
        self.sat_alto = self.sat_bajo = 0

    async def paso(self, ref, med, kp, ki, kd, aw=1):
        W, F, WA = self.W, self.F, self.WA
        WP = W + 1 + self.C
        L = self.UMAX << F
        e = ref - med
        de = self.med_ant - med
        self.med_ant = med
        pt = kp * e
        inc = ki * e
        para = aw and ((self.sat_alto and e > 0) or (self.sat_bajo and e < 0))
        if not para:
            s = _c2(self.acc + inc, WA)
            if aw:
                s = max(-L, min(L, s))
            self.acc = s
        dprod = kd * de
        self.dfil = _c2(self.dfil + ((dprod - self.dfil) >> self.FD), WP + 1)
        v = pt + self.acc + self.dfil
        vr = (v + (1 << (F - 1))) >> F
        self.sat_alto, self.sat_bajo = int(vr > self.UMAX), int(vr < -self.UMAX)
        u = max(-self.UMAX, min(self.UMAX, vr))
        return u, int(self.sat_alto or self.sat_bajo)

def test_pid():
    def pid_test(dut):
        model = PIDModel(**dut._ports)
        for i in range(1000):
            ref = randint(-1023, 1023)
            med = randint(-1023, 1023)
            kp = randint(-1024, 1024) / (1 << dut.F)
            ki = randint(-1024, 1024) / (1 << dut.C)
            kd = randint(-1024, 1024) / (1 << dut.FD)
            aw = i % 2
            u_model, sat_model = model.paso(ref, med, kp, ki, kd, aw)
            u_dut, sat_dut = dut.u.value.integer, dut.sat.value.integer

            if u_model != u_dut or sat_model != sat_dut:
                raise AssertionError(f"Ciclo {i}: Modelo espera ({u_model}, {sat_model}), obtuvo ({u_dut}, {sat_dut})")

    tf = TestFactory(test_pid)
    tf.add_option("W", 16, docstring="Width of the PID")
    tf.add_option("C", 18, docstring="Capacity of the PID")
    tf.add_option("F", 12, docstring="Fractional bits of the PID")
    tf.add_option("FD", 2, docstring="Derivative fractional bits of the PID")
    tf.add_option("UMAX", 1000, docstring="Upper limit of the output")
    tf.add_option("WA", 48, docstring="Width of the accumulator")

    return tf.generate_tests()

@cocotb.test()
def test_pid(dut):
    clock = Clock(dut.clk, 10, units="ns").start()
    reset = ResetManager(dut.reset)
    await RisingEdge(clock)

    dut.u.value <= 0
    dut.sat.value <= 0

    # Casos límite: ref=0, med=0; ref=1023, med=0; ref=-1023, med=0
    for i in range(3):
        ref = randint(-1023, 1023)
        med = randint(-1023, 1023)
        kp = randint(-1024, 1024) / (1 << dut.F)
        ki = randint(-1024, 1024) / (1 << dut.C)
        kd = randint(-1024, 1024) / (1 << dut.FD)
        aw = i % 2

        await RisingEdge(clock)

        u_model, sat_model = model.paso(ref, med, kp, ki, kd, aw)
        u_dut, sat_dut = dut.u.value.integer, dut.sat.value.integer

        if u_model != u_dut or sat_model != sat_dut:
            raise AssertionError(f"Ciclo {i}: Modelo espera ({u_model}, {sat_model}), obtuvo ({u_dut}, {sat_dut})")

    # Casos aleatorios
    for i in range(1000):
        ref = randint(-1023, 1023)
        med = randint(-1023, 1023)
        kp = randint(-1024, 1024) / (1 << dut.F)
        ki = randint(-1024, 1024) / (1 << dut.C)
        kd = randint(-1024, 1024) / (1 << dut.FD)
        aw = i % 2

        await RisingEdge(clock)

        u_model, sat_model = model.paso(ref, med, kp, ki, kd, aw)
        u_dut, sat_dut = dut.u.value.integer, dut.sat.value.integer

        if u_model != u_dut or sat_model != sat_dut:
            raise AssertionError(f"Ciclo {i}: Modelo espera ({u_model}, {sat_model}), obtuvo ({u_dut}, {sat_dut})")

    reset.release()
