import math

N, W = 8, 8
R = 2
D = len(redes.capas(redes.REDES["par_impar"](N), N))
LATENCIA = math.ceil(D / R)

def empaqueta(v, w=W):
    return sum((x & ((1 << w) - 1)) << (i * w) for i, x in enumerate(v))

def desempaqueta(bus, n=N, w=W):
    return [(bus >> (i * w)) & ((1 << w) - 1) for i in range(n)]

def ordena(v):
    return sorted(v)

class Ordenacion:
    def __init__(self):
        self.registros = [0] * math.ceil(D / R)
    
    async def proceso(self, ent_val, ent):
        if ent_val:
            valor = empaqueta(ent)
            for i in range(len(self.registros)):
                if (i + 1) % R == 0 or i == len(self.registros) - 1:
                    self.registros[i] = valor
        return desempaqueta(self.registros[-1])

async def main(dut):
    ordenador = Ordenacion()
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst <= 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst <= 0
    for i in range(LATENCIA + 1):
        if i < LATENCIA:
            dut.ent_val <= 0
            dut.ent <= 0
        else:
            v = [i % (2**W) for i in range(N)]
            dut.ent_val <= 1
            dut.ent <= empaqueta(v)
        await RisingEdge(dut.clk)

# Verilog code
verilog_code = f'''
module ordenacion(
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [63:0] ent,
    output reg sal_val,
    output reg [63:0] sal
);

reg [63:0] registros[{LATENCIA-1}:0];
integer i;

always @(posedge clk) begin
    if (rst) begin
        for (i = 0; i < {LATENCIA}; i = i + 1) begin
            registros[i] <= 0;
        end
    end else if (ent_val) begin
        integer valor;
        valor = {{8{ent[7:0]}}, {8{ent[15:8]}}, {8{ent[23:16]}}, {8{ent[31:24]}},
                 {8{ent[39:32]}}, {8{ent[47:40]}}, {8{ent[55:48]}}, {8{ent[63:56]}}};
        for (i = 0; i < {LATENCIA}; i = i + 1) begin
            if ((i + 1) % {R} == 0 || i == {LATENCIA - 1}) begin
                registros[i] <= valor;
            end
        end
    end else if (i < {LATENCIA}) begin
        sal_val <= 0;
        sal <= {{8{registros[i][7:0]}}, {8{registros[i][15:8]}},
               {8{registros[i][23:16]}}, {8{registros[i][31:24]}},
               {8{registros[i][39:32]}}, {8{registros[i][47:40]}},
               {8{registros[i][55:48]}}, {8{registros[i][63:56]}}};
    end else begin
        sal_val <= 1;
        sal <= {{8{registros[LATENCIA-1][7:0]}}, {8{registros[LATENCIA-1][15:8]}},
               {8{registros[LATENCIA-1][23:16]}}, {8{registros[LATENCIA-1][31:24]}},
               {8{registros[LATENCIA-1][39:32]}}, {8{registros[LATENCIA-1][47:40]}},
               {8{registros[LATENCIA-1][55:48]}}, {8{registros[LATENCIA-1][63:56]}}};
    end
end

endmodule
'''

print(verilog_code)
