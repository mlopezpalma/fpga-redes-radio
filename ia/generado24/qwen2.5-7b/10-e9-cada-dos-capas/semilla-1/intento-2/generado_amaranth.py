# Verilog code
verilog_code = '''\
module ordenacion(
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [63:0] ent,
    output reg sal_val,
    output reg [63:0] sal
);

reg [63:0] registros[2];
integer i;

always @(posedge clk) begin
    if (rst) begin
        for (i = 0; i < 3; i = i + 1) begin
            registros[i] <= 0;
        end
    end else if (ent_val) begin
        integer valor;
        valor = {{8{ent[7:0]}}, {8{ent[15:8]}}, {8{ent[23:16]}}, {8{ent[31:24]}},
                 {8{ent[39:32]}}, {8{ent[47:40]}}, {8{ent[55:48]}}, {8{ent[63:56]}}};
        for (i = 0; i < 3; i = i + 1) begin
            if ((i + 1) % 2 == 0 || i == 2) begin
                registros[i] <= valor;
            end
        end
    end else if (i < 3) begin
        sal_val <= 0;
        sal <= {{8{registros[i][7:0]}}, {8{registros[i][15:8]}},
               {8{registros[i][23:16]}}, {8{registros[i][31:24]}},
               {8{registros[i][39:32]}}, {8{registros[i][47:40]}},
               {8{registros[i][55:48]}}, {8{registros[i][63:56]}}};
    end else begin
        sal_val <= 1;
        sal <= {{8{registros[2][7:0]}}, {8{registros[2][15:8]}},
               {8{registros[2][23:16]}}, {8{registros[2][31:24]}},
               {8{registros[2][39:32]}}, {8{registros[2][47:40]}},
               {8{registros[2][55:48]}}, {8{registros[2][63:56]}}};
    end
end

endmodule
'''

print(verilog_code)
