module crc_paralelo(
    input  wire        clk,
    input  wire        rst,
    input  wire [W-1:0] data_in,
    output reg         crc_out,
    output reg         residuo_ok,
    parameter          POLY = 'h8c1b, // polinomio de CRC (por defecto)
                        INIT = 'hff,  // valor inicial del registro
                        XOROUT = 'hf0, // valor a xor con el estado
                        D = 8,      // bits de mensaje por ciclo
                        REFLEJADO = 1 // si es 1, bit 0 de cada palabra entra primero
);

reg [W-1:0] estado; // registro para almacenar el estado del LFSR

// función para calcular el siguiente estado del LFSR
function [W-1:0] next_state;
    input [W-1:0] estado_actual;

    for (int i = 0; i < D; i++) begin
        next_state[W-i-1] = estado_actual[W-i-1];
    end

    if (REFLEJADO) begin
        // si REFLEJADO es 1, se refleja el polinomio
        for (int i = 0; i < D/2; i++) begin
            next_state[i] ^= estado_actual[D-1-i];
            next_state[D-1-i] ^= estado_actual[i];
        end

        // si D es impar, se procesa el bit más a la derecha de manera especial
        if (D % 2 == 1) begin
            next_state[0] ^= estado_actual[D/2];
        end
    end else begin
        for (int i = 0; i < D; i++) begin
            next_state[i] ^= estado_actual[W-1-i];
        end
    end

    // se calcula el resto del polinomio
    if (POLY[D-1]) begin
        next_state[0] ^= estado_actual[0];
    end
endfunction

// procesamiento sincrono
always @(posedge clk or posedge rst) begin
    if (rst) begin
        estado <= INIT;
    end else begin
        // carga inicial del registro
        if (!rst && data_in != 'b0) begin
            stato <= INIT ^ XOROUT;
        end

        // procesamiento de los datos
        for (int i = 0; i < D; i++) begin
            stato <= next_state(stato, data_in[i]);
        end
    end
end

// salida del CRC
assign crc_out = estado ^ XOROUT;

// salida del residuo
assign residuo_ok = (estado == INIT);

endmodule
