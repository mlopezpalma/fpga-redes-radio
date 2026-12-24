module fm_discriminador #(parameter W=16, F=8, ALFA=5240)
    (
        input  wire clk,
        input  wire rst_n,
        input  wire [W-1:0] x_sal,
        output reg signed [F-1:0] audio,
        output reg signed [W-1:0] frec
    );
    
    // Cordic Vector
    cordic_vector #(W, F, 4) UUT (
        .clk(clk),
        .rst(rst_n),
        .x(x_sal),
        .z(z)
    );

    // Registros y señales de salida
    reg signed [W-1:0] z_anterior;
    reg signed [F-1:0] acc;
    reg valid = 0;

    always @(posedge clk) begin
        if (!rst_n) begin
            z_anterior <= 0;
            acc <= 0;
            valid <= 0;
        end else begin
            // Actualizar el valor de salida en cada ciclo
            case (valid)
                1'b0: begin
                    d = z - z_anterior; // W bits
                    acc <= (((d<<F) - acc)*ALFA + 2^15) >>> 16;
                    valid <= 1'b1;
                end
                default: begin
                    audio <= (acc + 2^(F-1)) >>> F;
                    frec <= d;
                    modulo <= x_sal;
                    z_anterior <= z;
                    acc <= 0;
                    valid <= 1'b0;
                end
            endcase
        end
    end

endmodule // fm_discriminador

// Instancia del módulo Cordic Vector
module cordic_vector #(parameter W, F, N)
    (
        input  wire clk,
        input  wire rst_n,
        input  wire [W-1:0] x,
        output reg signed [F-1:0] z
    );

    // Instancia del módulo Cordic Vector (no se reescribe)

endmodule // cordic_vector

// Módulo Cordic Vector (de la solución original)
module cordic_vector #(parameter W, F, N)
    (
        input  wire clk,
        input  wire rst_n,
        input  wire [W-1:0] x,
        output reg signed [F-1:0] z
    );
    
    // Código del módulo Cordic Vector (no se reescribe)

endmodule // cordic_vector
