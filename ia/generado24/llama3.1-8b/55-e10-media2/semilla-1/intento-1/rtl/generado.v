// Módulo de memoria para guardar la suma horizontal de cada línea par
module mem_line (
    input clk,
    input rst,
    input [7:0] pix_e,
    output reg [15:0] sum_line
);

reg [15:0] line_mem [0:(2**ANCHO)-1];
reg [15:0] cur_sum;

always @(posedge clk)
begin
    if (rst)
        line_mem <= '{default:16'd0};
    else
    begin
        // Guarda la suma horizontal de cada línea par en memoria
        for (int i = 0; i < ANCHO; i++)
            line_mem[i] <= line_mem[i][7:0] + pix_e;
        
        // Calcula la suma actual de la línea par
        cur_sum <= line_mem[ANCHO/2];
    end
end

// Módulo de media 2×2 con paso 2
module media2 (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [8*C-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [8*C-1:0] pix_s
);

reg [15:0] sum_line;
reg [7:0] a, b, c, d;

always @(posedge clk)
begin
    if (rst)
        {val_s, sof_s, pix_s} <= '{default:0};
    else
    begin
        // Lee la suma horizontal de la línea par actual de memoria
        sum_line <= mem_line.cur_sum;
        
        // Calcula los valores a, b, c y d para la media 2×2
        if (sof_e)
            {a, b, c, d} <= {pix_e[8*C-1:8*C-9], pix_e[8*C-10:8*C-11], pix_e[8*C-12:8*C-13], pix_e[8*C-14:8*C-15]};
        else
            {a, b, c, d} <= {pix_e[8*C-1:8*C-9], pix_e[8*C-10:8*C-11], pix_e[8*C-12:8*C-13], pix_e[8*C-14:8*C-15]};
        
        // Calcula la media 2×2 con paso 2
        {val_s, sof_s, pix_s} <= {(sum_line + a + b + c + d + 2) >> 2};
    end
end

endmodule

module top (
    input clk,
    input rst,
    input [8*C-1:0] pix_e,
    output reg [8*C-1:0] pix_s
);

media2 #(.ANCHO(26), .C(4)) media2_inst (
    .clk(clk),
    .rst(rst),
    .val_e(1'b0),
    .sof_e(1'b0),
    .pix_e(pix_e),
    .val_s(),
    .sof_s(),
    .pix_s(pix_s)
);

endmodule
