module fm_producto #(parameter W=16) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] i_ent,
    input wire [W-1:0] q_ent,
    output reg [W+1:0] val_sal,
    output reg [W+1:0] frec
);

reg [2*W-1:0] i_reg, q_reg;
wire [2*W-1:0] prod1, prod2;

// Registro para almacenar los valores de entrada anteriores
always @(posedge clk or posedge rst) begin
    if (rst)
        i_reg <= 0;
    else if (val_ent)
        i_reg <= {i_reg[W-1:0], i_ent};
end

always @(posedge clk or posedge rst) begin
    if (rst)
        q_reg <= 0;
    else if (val_ent)
        q_reg <= {q_reg[W-1:0], q_ent};
end

// Cálculo de los productos cruzados
assign prod1 = i_reg[2*W-1:W] * q_ent;
assign prod2 = q_reg[2*W-1:W] * i_ent;

// Calcular la frecuencia discriminada
always @(posedge clk or posedge rst) begin
    if (rst)
        val_sal <= 0;
    else if (val_ent)
        val_sal <= (prod1 - prod2) >> (W-1);
end

assign frec = val_sal;

endmodule
