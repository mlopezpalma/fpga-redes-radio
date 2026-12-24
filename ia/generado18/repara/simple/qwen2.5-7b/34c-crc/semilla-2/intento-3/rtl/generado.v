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

// Inicializar el estado con INIT en el primer ciclo si rst está activado
always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= INIT;
        crc_out <= 0; // Inicializar crc_out en el reset
        residuo_ok <= 0; // Inicializar residuo_ok en el reset
    end else if (~REFLEJADO) begin
        state <= state ^ poly_reg;
        crc_out <= state ^ XOROUT; // Actualizar crc_out después del primer ciclo
        if (state == POLY) begin
            residuo_ok <= 1;
        end else begin
            residuo_ok <= 0;
        end
    end else begin
        state <= {data_in, state[W-2:0]} ^ poly_reg;
        crc_out <= state ^ XOROUT; // Actualizar crc_out después del primer ciclo
        if (state == POLY) begin
            residuo_ok <= 1;
        end else begin
            residuo_ok <= 0;
        end
    end
end

endmodule
