module horner8(
    input clk,
    input rst_n,
    input [W-1:0] val_ent,
    input [W-1:0] x,
    output reg signed [W-1:0] c0, c1, c2, c3, c4,
    output reg signed [F-1:0] y,
    output reg val_sal
);

// Registros de entrada
reg signed [W-1:0] r_x;
reg signed [W-1:0] r_c0, r_c1, r_c2, r_c3, r_c4;

// Calculo del producto en Q1.15
wire [2*W+F-1:0] prod;

assign prod = (c4 * x + c3) * x + c2) * x + c1) * x + c0 >>> F;

// Registro de suma
reg signed [F-1:0] r_sum;

// Calculo del producto en Q1.15
wire [2*W+F-1:0] prod_sum;

assign prod_sum = (r_x * r_c4 + r_c3) * r_x + r_c2) * r_x + r_c1) * r_x + r_c0 >>> F;

// Registro de suma
reg signed [F-1:0] r_sum_sum;

// Calculo del producto en Q1.15
wire [2*W+F-1:0] prod_sum_sum;

assign prod_sum_sum = (r_c3 * r_x + r_c2) * r_x + r_c1) * r_x + r_c0 >>> F;

// Registro de suma
reg signed [F-1:0] r_sum_sum_sum;

// Calculo del producto en Q1.15
wire [2*W+F-1:0] prod_sum_sum_sum;

assign prod_sum_sum_sum = (r_c2 * r_x + r_c1) * r_x + r_c0 >>> F;

// Registro de suma
reg signed [F-1:0] r_sum_sum_sum_sum;

// Calculo del producto en Q1.15
wire [2*W+F-1:0] prod_sum_sum_sum_sum;

assign prod_sum_sum_sum_sum = (r_c1 * r_x + r_c0 >>> F;

// Registro de suma
reg signed [F-1:0] r_sum_sum_sum_sum_sum;

// Calculo del producto en Q1.15
wire [2*W+F-1:0] prod_sum_sum_sum_sum_sum;

assign prod_sum_sum_sum_sum_sum = (r_c0 * r_x >>> F;

// Registro de suma
reg signed [F-1:0] y_reg;

// Calculo final del producto en Q1.15
wire [2*W+F-1:0] prod_final;

assign prod_final = prod_sum_sum_sum_sum_sum >>> F;

// Salida
assign y = y_reg;
assign val_sal = (r_sum_sum_sum_sum_sum != 0);

// Sincronización con el reloj
always @(posedge clk)
begin
    if (!rst_n)
        begin
            r_x <= 0;
            c0 <= 0;
            c1 <= 0;
            c2 <= 0;
            c3 <= 0;
            c4 <= 0;
            y_reg <= 0;
            val_sal <= 0;
        end
    else
        begin
            r_x <= val_ent;
            c0 <= prod_final[W-1:F];
            c1 <= prod_final[F-1:2*F-W];
            c2 <= prod_final[2*F-W-1:3*F-2*W];
            c3 <= prod_final[3*F-2*W-1:4*F-3*W];
            c4 <= prod_final[4*F-3*W-1:5*F-4*W];
            y_reg <= r_sum_sum_sum_sum_sum;
        end
end

// Registro de suma
always @(posedge clk)
begin
    if (!rst_n)
        begin
            r_sum <= 0;
            r_sum_sum <= 0;
            r_sum_sum_sum <= 0;
            r_sum_sum_sum_sum <= 0;
            r_sum_sum_sum_sum_sum <= 0;
        end
    else
        begin
            r_sum <= prod >>> F;
            r_sum_sum <= prod_sum >>> F;
            r_sum_sum_sum <= prod_sum_sum >>> F;
            r_sum_sum_sum_sum <= prod_sum_sum_sum >>> F;
            r_sum_sum_sum_sum_sum <= prod_sum_sum_sum_sum >>> F;
        end
end

// Registro de suma final
always @(posedge clk)
begin
    if (!rst_n)
        begin
            y_reg <= 0;
        end
    else
        begin
            y_reg <= r_sum_sum_sum_sum_sum;
        end
end

endmodule
