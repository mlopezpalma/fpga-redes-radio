// Módulo con el codificador TMDS según la norma DVI 1.0.
module tmds(
    input clk,
    input rst, // Sincronismo: activo alto (alta frecuencia)
    input de,  // Deactivado: no se transmite nada.
    input [1:0] c, // Código de control: {C1, C0} según la norma DVI 1.0
    input [7:0] d, // Dato a codificar (8 bits).
    output reg [9:0] q, // Salida del codificador.
    output wire signed[7:0] cnt // Disparidad acumulada con signo (-8 a 8)
);

// Etapa 1: minimizar transiciones
reg [8:0] q_m; // Quito[7:0] en la etapa 2.

always @(posedge clk) begin
    if (rst) begin
        cnt <= 'd0;
        q <= control(c);
    end else if (!de) begin
        // Si de = 0, no se transmite nada. En este caso, el carácter de control es
        // el mismo que en la entrada.
        q <= control(c);
    end else begin
        // Primera etapa: minimizar transiciones.
        q_m[8] <= (d[7] ^ d[6]);
        for (int i = 7; i >= 1; i--) begin
            q_m[i] <= (q_m[i + 1] ^ d[i]) ^ ((i > 4 || ((i == 4) && (!d[0]))));
        end
        // Segunda etapa: inversión según la disparidad acumulada.
        if (rst) begin
            cnt <= 'd0;
        end else begin
            cnt <= cnt + (q_m[8] ? -2 : 2);
            for (int i = 7; i >= 1; i--) begin
                q[i] <= q_m[i] ^ ((cnt > 0 && q_m[i]) || (cnt < 0 && !q_m[i]));
            end
        end
    end
end

// Carácter de control según la norma DVI 1.0.
function [9:0] control;
    input [1:0] c;
    begin
        case ({c, 2'b00})
            3'b000: return 'b1101010100;
            3'b001: return 'b0010101011;
            3'b010: return 'b0101010100;
            3'b011: return 'b1010101011;
        endcase
    end
endfunction

endmodule
