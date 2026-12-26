module cic_poda #(parameter R=16, parameter N=4, parameter M=1, parameter WIN=16, parameter WOUT=16, localparam PODA=(1, 4, 7, 10, 11, 12, 13, 14, 16))(
    input wire clk,
    input wire rst,
    input wire signed [WIN-1:0] x,
    input wire x_val,
    output reg signed [WOUT-1:0] y,
    output reg y_val
);
    localparam B = WIN - WOUT;
    reg signed [B-1:0] integrador [N-1:0];
    reg signed [WOUT-1:0] salida_exacta [N-1:0];
    reg signed [WOUT-1:0] salida_poda;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            y_val <= 0;
            for (integer i = 0; i < N; i = i + 1) begin
                integrador[i] <= 0;
                salida_exacta[i] <= 0;
            end
        end else if (x_val) begin
            for (integer i = 0; i < N; i = i + 1) begin
                if (i == 0)
                    integrador[i] <= x;
                else
                    integrador[i] <= integrador[i-1] + integrador[i-1];
                salida_exacta[i] <= integrador[i] >> (B - WOUT);
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) y_val <= 0;
        else if (x_val && N > 0) begin
            salida_poda = {PODA[8], PODA[7], PODA[6], PODA[5], PODA[4], PODA[3], PODA[2], PODA[1], 1'b0} & integrador[N-1];
            y <= salida_poda >> (B - WOUT);
            y_val <= x_val;
        end
    end

endmodule
