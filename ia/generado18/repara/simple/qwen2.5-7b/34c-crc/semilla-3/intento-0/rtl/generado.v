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
    input wire [W-1:0] data_in,
    output reg [W-1:0] crc_out,
    output reg residuo_ok
);
    localparam LFSR_LEN = $clog2(D);

    // Registro para almacenar el estado del CRC
    reg [W-1:0] state_reg;
    
    // Inicialización del CRC con INIT en el primer ciclo
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state_reg <= INIT;
        end else if (state_reg == D-1) begin
            state_reg <= 0;
            crc_out <= state_reg ^ XOROUT;
        end else begin
            state_reg <= state_reg + 1;
        end
    end

    // LFSR para procesar los bits de datos
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < D; i = i + 1) begin
                state_reg[i] <= data_in[i];
            end
        end else if (state_reg == D-1) begin
            // Implementación del LFSR para procesar los bits de datos
            for (integer i = 0; i < D; i = i + 1) begin
                logic [W-1:0] next_state;
                unique casez ({REFLEJADO, state_reg[i], data_in[i]})
                    // Caso de reflejo y XOR con POLY
                    3'b010: next_state = state_reg ^ POLY; // Reflejado y XOR con POLY
                    default: next_state = state_reg;
                endcase
                state_reg[i] <= next_state[i];
            end
            crc_out <= state_reg ^ XOROUT;
        end else begin
            for (integer i = 0; i < D; i = i + 1) begin
                state_reg[i] <= data_in[i];
            end
        end
    end

    // Verificación del residuo OK
    assign residuo_ok = (state_reg == POLY);
endmodule
