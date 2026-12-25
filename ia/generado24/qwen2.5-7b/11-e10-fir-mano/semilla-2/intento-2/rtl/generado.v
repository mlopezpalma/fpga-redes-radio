module fir_hls (
    input clk,
    input rst,
    input [15:0] x_dato,
    input x_valido,
    output reg x_listo,
    output [15:0] y_dato,
    input y_valido,
    output reg y_listo,
    input avanza
);

parameter N = 16;
localparam FRAC = 15;

localparam COEF[7:0] = 8'b1111_1111_0111_1111, 8'b1111_1100_0111_0000, 8'b1111_0111_0011_0111, 
                       8'b1110_0111_0000_1100, 8'b1101_0011_0000_0110, 8'b1010_0001_0000_0010,
                       8'b0100_0000_0000_0010, 8'b0011_1111_0000_0001;

reg [15:0] reg_x_dato [N-1:0];
wire signed [31:0] acc;
wire y_valido_int;
reg y_listo_int;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        x_listo <= 1'b0;
        y_listo_int <= 1'b0;
    end else begin
        x_listo <= ~y_valido | y_listo_int & avanza;
        y_listo_int <= avanza;
    end
end

always @(posedge clk) begin
    if (x_valido) reg_x_dato[0] <= x_dato;
    for (integer i = 1; i < N; i = i + 1) reg_x_dato[i] <= reg_x_dato[i-1];
end

assign acc = {COEF[7], COEF[6], COEF[5], COEF[4], COEF[3], COEF[2], COEF[1], COEF[0],
              reg_x_dato[0], reg_x_dato[1], reg_x_dato[2], reg_x_dato[3], reg_x_dato[4], 
              reg_x_dato[5], reg_x_dato[6], reg_x_dato[7]}[31:16] >> 15;

assign y_valido_int = (acc >= -32768) & (acc <= 32767);

always @(posedge clk or posedge rst) begin
    if (rst) y_dato <= 16'd0;
    else if (y_valido_int) y_dato <= {acc[15:0], 1'b0};
end

assign y_listo = y_valido & y_listo_int;

endmodule
