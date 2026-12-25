module fir_hls
import fir_coef_pkg::*;

input wire clk, rst;
input wire [15:0] x_dato;
output reg y_dato;
output reg y_valido;
input wire x_valido;
output reg x_listo;

reg [31:0] acc_reg;
reg [15:0] h_reg [15:0];
reg [15:0] x_reg [15:0];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y_dato <= 16'b0;
        y_valido <= 1'b0;
        acc_reg <= 32'b0;
        for (int i = 0; i < 16; i = i + 1) begin
            h_reg[i] <= fir_coef[i];
            x_reg[i] <= 16'b0;
        end
    end else if (~x_listo & ~y_valido | y_listo) begin
        acc_reg <= 32'b0;
        for (int i = 0; i < 15; i = i + 1) begin
            x_reg[i] <= x_reg[i+1];
        end
        x_reg[15] <= x_dato;
    end else if (~x_listo & ~y_valido | y_listo) begin
        for (int i = 0; i < 16; i = i + 1) begin
            acc_reg <= acc_reg + (h_reg[i] * x_reg[15-i]);
        end
    end else if (~x_listo & ~y_valido | y_listo) begin
        y_dato <= {acc_reg[30:15], 16'b0};
        y_valido <= 1'b1;
        acc_reg <= 32'b0;
    end else begin
        y_valido <= 1'b0;
    end
end

assign x_listo = avanza;

endmodule
