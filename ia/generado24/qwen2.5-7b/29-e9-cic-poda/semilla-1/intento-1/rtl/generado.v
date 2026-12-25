module cic_poda #(
    parameter R = 16,
    parameter N = 4,
    parameter M = 1,
    parameter WIN = 16,
    parameter WOUT = 16
) (
    input wire clk,
    input wire rst,
    input signed [WIN-1:0] x,
    input wire x_val,
    output reg signed [WOUT-1:0] y,
    output reg y_val
);
    localparam B = (R / 2**M) * N;
    localparam Poda = 1{N{1'b1}} << M | {N{1'b0}};
    
    reg signed [WIN-1:0] x_reg [B-1:0];
    reg signed [WOUT-1:0] y_reg [N-1:0];
    reg [M-1:0] integrador_reg [N-1:0];
    reg [M-1:0] peine_reg [N-1:0];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_val <= 0;
            y_val <= 0;
            for (integer i = 0; i < N; i = i + 1) begin
                integrador_reg[i] <= 0;
                peine_reg[i] <= 0;
                y_reg[i] <= 0;
            end
        end else begin
            x_val <= 0;
            for (integer i = 0; i < B; i = i + 1) begin
                if (i == 0)
                    x_reg[i] <= x;
                else
                    x_reg[i] <= x_reg[i-1];
            end
            
            for (integer i = 0; i < N; i = i + 1) begin
                integrador_reg[i] <= integrador_reg[i] + x_reg[(i+1)*R/2**M - 1];
                peine_reg[i] <= (integrador_reg[i] >> M) & Poda;
            end
            
            y_val <= 1;
            for (integer i = 0; i < N; i = i + 1) begin
                y_reg[i] <= y_reg[i] + peine_reg[i];
            end
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
        end else if (y_val) begin
            y <= y_reg[N-1];
        end
    end
endmodule
