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

// Inicialización del polinomio en la primera etapa
always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= INIT;
        poly_reg <= POLY;
    end else if (~REFLEJADO) begin
        // No reflejo, simplemente XOR con el polinomio
        state <= state ^ poly_reg;
    end else begin
        // Reflejo: XOR con el polinomio y reflejar los bits
        state <= {data_in, state[W-2:0]} ^ poly_reg;
    end
end

// Actualización del CRC y residuo en cada ciclo de D
always @(posedge clk or negedge rst) begin
    if (!rst) begin
        crc_out <= 0;
        residuo_ok <= 0;
    end else if (D == 8) begin
        poly_reg <= POLY;
        crc_out <= state ^ XOROUT;
        if (state == POLY) residuo_ok <= 1;
        else residuo_ok <= 0;
    end else if (D == 4) begin
        // Actualizar solo los bits relevantes para D=4
        poly_reg[7:0] <= POLY[7:0];
        poly_reg[15:8] <= POLY[23:16];
        poly_reg[23:16] <= POLY[31:24];
        crc_out <= state ^ XOROUT;
        if (state == POLY) residuo_ok <= 1;
        else residuo_ok <= 0;
    end else if (D == 2) begin
        // Actualizar solo los bits relevantes para D=2
        poly_reg[15:0] <= POLY[15:0];
        poly_reg[31:16] <= POLY[31:16];
        crc_out <= state ^ XOROUT;
        if (state == POLY) residuo_ok <= 1;
        else residuo_ok <= 0;
    end else begin
        // Actualizar todos los bits para D=8, pero solo reflejar si REFLEJADO = 1
        poly_reg[31:W] <= POLY[W-1:0];
        crc_out <= state ^ XOROUT;
        if (state == POLY) residuo_ok <= 1;
        else residuo_ok <= 0;
    end
end

endmodule
