module motor_burbujas #(parameter P=32, parameter NZ=8, parameter Memoria=4, parameter escrituras=16, parameter palabras_entrada=16, parameter forma=1) (
    input wire rst,
    input wire [P-1:0] instruccion,
    output reg val_sal,
    output reg [15:0] burbujas
);

localparam L_LIM = (1 << NZ) - 2; // Calcular la latencia máxima sin burbujas

// Inicialización de variables
always @(posedge rst or posedge instruccion) begin
    if (rst)
        val_sal <= 1'b0;
    else
        val_sal <= 1'b1;
end

reg [L_LIM+7:0] ciclos;

always @(posedge rst or posedge instruccion) begin
    if (rst) begin
        ciclos <= 8'b0;
        burbujas <= 16'b0;
    end else begin
        // Comparar ciclos con modelo.py
        case(latencia_memoria)
            3'b000: begin
                // Latencia mínima, no hay burbujas
                if (ciclos < P+NZ) begin
                    burbujas <= {16{ciclos[P+NZ-1]}};
                end else if (ciclos == P+NZ) begin
                    val_sal <= 1'b0;
                end
            end
            3'b001: begin
                // Latencia de 1 ciclo, burbuja en el primer ciclo sin peso
                if (ciclos < P+NZ-1) begin
                    burbujas <= {16{ciclos[P+NZ-2]}};
                end else if (ciclos == P+NZ-1) begin
                    val_sal <= 1'b0;
                end
            end
        // Agregar casos para otras latencias según sea necesario
        default: begin
            burbujas <= 16'b0;
            val_sal <= 1'b1;
        end
        endcase
    end
end

// Simulación de la red y cálculos de ciclos
always @(posedge rst or posedge instruccion) begin
    if (rst)
        ciclos <= 8'b0;
    else
        ciclos <= ciclos + 1;
end

reg [2:0] latencia_memoria;

// Asignar latencia_memoria basada en el modelo.py
always @(posedge rst or posedge instruccion) begin
    if (rst)
        latencia_memoria <= 3'b000;
    else
        latencia_memoria <= {2'b0, Memoria}; // Simulación simplificada para la latencia de memoria
end

endmodule
