module crc_paralelo #(
    parameter W = 32,
    parameter POLY = 32'h04C11DB7,
    parameter INIT = 32'h00000000,
    parameter XOROUT = 32'h00000000,
    parameter D = 8,
    parameter REFLEJADO = 1
) (
    input wire clk,
    input wire rst,
    input wire [D-1:0] data_in,
    output reg [W-1:0] crc_out,
    output reg residuo_ok
);

reg [W-1:0] state;
reg [W-1:0] poly_reg;

always @(posedge clk or posedge rst) begin
    if (rst) state <= INIT;
    else if (~REFLEJADO) state <= state ^ poly_reg;
    else state <= {data_in, state[W-2:0]} ^ poly_reg;
end

always @(posedge clk or negedge rst) begin
    if (!rst) crc_out <= 0;
    else if (D == 8) begin
        poly_reg <= POLY;
        crc_out <= state ^ XOROUT;
        if (state == 32'h04C11DB7) residuo_ok <= 1;
        else residuo_ok <= 0;
    end else if (D == 4) begin
        poly_reg[7:0] <= POLY[7:0];
        poly_reg[15:8] <= POLY[23:16];
        poly_reg[23:16] <= POLY[31:24];
        crc_out <= state ^ XOROUT;
        if (state == 32'h04C11DB7) residuo_ok <= 1;
        else residuo_ok <= 0;
    end else if (D == 2) begin
        poly_reg[15:0] <= POLY[15:0];
        poly_reg[31:16] <= POLY[31:16];
        crc_out <= state ^ XOROUT;
        if (state == 32'h04C11DB7) residuo_ok <= 1;
        else residuo_ok <= 0;
    end else begin
        poly_reg[31:W] <= POLY[W-1:0];
        crc_out <= state ^ XOROUT;
        if (state == 32'h04C11DB7) residuo_ok <= 1;
        else residuo_ok <= 0;
    end
end

endmodule
