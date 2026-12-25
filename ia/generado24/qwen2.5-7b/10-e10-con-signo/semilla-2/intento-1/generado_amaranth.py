import os

N = 4
W = 12

def red_bitonica(N, W):
    def comparador(a, b):
        if (a > b).signed:
            return a, b
        else:
            return b, a
    
    capas = []
    for i in range(N - 1):
        capas.append([])
        for j in range(2 ** (i + 1)):
            idx_a = 2 * j
            idx_b = 2 * j + 1
            if idx_a < N and idx_b < N:
                capas[i].append(comparador(a[idx_a], a[idx_b]))
    
    return [capa for sub_capa in capas for capa in sub_capa]

def exportar_verilog(N, W):
    with open('ordenacion.v', 'w') as f:
        f.write(f'''module ordenacion (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [47:0] ent,
    output reg sal_val,
    output reg [47:0] sal
);
reg [11:0] comparador_out;
reg [47:0] datos[{N-1}:0];
wire signed [11:0] a, b;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        sal_val <= 0;
        sal <= 48'h0000_0000_0000;
    end else if (ent_val) begin
        {', '.join([f'datos[{i}] <= ent[{(N-i-1)*W+(W-1)}:{(N-i-1)*W}];' for i in range(N)])}
        
        // Capa 1
        a = datos[0];
        b = datos[1];
        comparador_out = {comparador('a', 'b')[0]};
        
        // Capa 2
        a = comparador_out;
        b = datos[2];
        comparador_out = {comparador('a', 'b')[0]};
        
        // Capa 3 (última)
        a = comparador_out;
        b = datos[3];
        comparador_out = {comparador('a', 'b')[0]};
        
        sal_val <= 1;
        sal <= {comparador_out};
    end else begin
        sal_val <= 0;
        sal <= 48'h0000_0000_0000;
    end
end

endmodule

''')

exportar_verilog(N, W)
