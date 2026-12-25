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
    localparam Poda = {1{1'b1}, 4{1'b0}}; // Máscara para la poda de Hogenauer

    reg signed [WIN-1:0] x_reg [R*N-1:0];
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
        end else if (x_val) begin
            x_reg[0] <= x;
            for (integer i = 1; i < R*N; i = i + 1) begin
                x_reg[i] <= x_reg[i-1];
            end
            
            for (integer i = 0; i < N; i = i + 1) begin
                integrador_reg[i] <= integrador_reg[i] + x_reg[(i+1)*R - 1];
                peine_reg[i] <= {M{1'b0}} | (integrador_reg[i][M-1:0] & Poda);
            end
            
            for (integer i = 0; i < N; i = i + 1) begin
                y_reg[i] <= y_reg[i] + peine_reg[i];
            end
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 4'b0;
            y_val <= 0;
        end else if (y_val) begin
            y <= y_reg[N-1];
            y_val <= 1;
        end
    end
endmodule
