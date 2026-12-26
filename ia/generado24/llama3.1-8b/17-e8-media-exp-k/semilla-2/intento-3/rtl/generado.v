module media_exp_k (
    input clk,
    input rst_n, // Síncrono negado
    input x_val,
    input [W-1:0] x,
    input [KB-1:0] k,
    output reg [W+G+1:0] acc,
    output reg [W-1:0] y,
    output reg y_val
);

reg [LATENCIA-1:0] [W+G+1:0] acc_reg;
reg [W-1:0] y_reg;

parameter W = 16;
parameter G = 8;
parameter LATENCIA = 2;
parameter KB = 3;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        acc <= 0;
        y <= 0;
        y_val <= 0;
    end else begin
        if (x_val) begin
            acc <= acc + (((x << G) - acc) >> k);
            y <= (acc + (1 << (G - 1))) >> G;
        end
    end
end

assign acc_reg = {LATENCIA{acc}};
assign y_reg = y;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        acc_reg <= 0;
    end else begin
        if (x_val) begin
            acc_reg <= acc_reg + (((x << G) - acc_reg) >> k);
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        y_reg <= 0;
    end else begin
        if (x_val) begin
            y_reg <= (acc_reg + (1 << (G - 1))) >> G;
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        y_val <= 0;
    end else begin
        y_val <= y_reg;
    end
end

endmodule
