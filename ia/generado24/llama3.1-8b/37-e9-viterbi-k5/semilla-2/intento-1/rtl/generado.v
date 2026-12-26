module viterbi_k5(
    input clk,
    input rst,
    input inicio,
    output reg val_ent,
    output [2:0] r0,
    output [2:0] r1,
    output fin,
    output val_sal,
    output bit_sal,
    output [7:0] pos_sal,
    output ocupado
);

parameter K = 5;
parameter G0 = 23'h17; // Generador 23 octal (binario)
parameter G1 = 35'h21; // Generador 35 octal (binario)
parameter Q = 3;
parameter W = 8;
parameter PEN = (K-1)*2*(1<<Q)-1 + 1;

reg [W-1:0] metricas[K-1:0]; // Métricas de la trama
reg [7:0] pos; // Posición actual en la trama
reg [3:0] r; // Registro de los generadores

initial begin
    val_ent = 1'b0;
    for (int i = 0; i < K-1; i++) begin
        metricas[i] = 'h0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        pos = 'b0;
        r = 'b0;
        val_ent = 1'b0;
    end else if (inicio) begin
        // Inicio de la trama, sin símbolo
        val_ent = 1'b0;
        metricas[0] = 'h0;
        pos = 'b0;
        r = 'b0;
    end else if (pos == PEN) begin
        // Fin de la trama, rastreo de la última posición a la 0 sin las K-1 colas
        fin = 1'b1;
        val_sal = metricas[0];
        bit_sal = r[2];
        pos_sal = pos;
        ocupado = 1'b0; // No se ocupa el registro de salida
    end else begin
        // Procesamiento de la trama
        if (pos < PEN) begin
            // Lectura del símbolo actual
            case (r[2])
                3'h0: begin
                    metricas[0] = metricas[0] + G1 * (r0[pos] ^ r1[pos]);
                end
                3'h1: begin
                    metricas[0] = metricas[0] - G1 * (r0[pos] ^ r1[pos]);
                end
                default: begin
                    $error("Error en la lectura del símbolo");
                end
            endcase

            // Actualización de las métricas y el registro de generadores
            for (int i = 0; i < K-2; i++) begin
                metricas[i+1] = metricas[i];
            end
            metricas[K-1] = metricas[K-2];

            pos = pos + 1;
        end else if (pos == PEN) begin
            // Rastreo de la última posición a la 0 sin las K-1 colas
            fin = 1'b1;
            val_sal = metricas[0];
            bit_sal = r[2];
            pos_sal = pos;
            ocupado = 1'b0; // No se ocupa el registro de salida
        end else begin
            $error("Error en la procesamiento de la trama");
        end
    end

endmodule
