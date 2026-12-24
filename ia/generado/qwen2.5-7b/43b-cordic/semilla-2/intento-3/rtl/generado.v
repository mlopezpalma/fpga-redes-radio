module cordic #(parameter W=16, parameter ITER=16, parameter G=4) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire signed [W-1:0] x_ent,
    input wire signed [W-1:0] y_ent,
    input wire [W-1:0] z_ent,
    output reg val_sal,
    output reg signed [W+2*G-1:0] x_sal,
    output reg signed [W+2*G-1:0] y_sal
);
    localparam M = 1 << (W - 1);
    localparam G_guard = G + 2;
    
    reg signed [W+2*G-1:0] x, y;
    reg [W-1:0] z;
    wire [31:0] atan_val;

    // Prerotación
    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            x <= 0;
            y <= 0;
            z <= 0;
        end else if (val_ent && !val_sal) begin
            x <= x_ent;
            y <= y_ent;
            z <= z_ent;
            
            // Prerotación de π si |z| ≥ π/2
            if ((z >> (W - 1)) ^ (z >> (W - 2))) & 1 && !(z < M) begin
                x <= -x;
                y <= -y;
                z <= z ^ (M);
            end
            
            // Gira el ángulo z en ITER etapas
            for (integer i = 0; i < ITER; i = i + 1) begin : cordic_loop
                atan_val <= atan32(i);
                if ((z >> (W - 1)) ^ (z >> (W - 2))) & 1 && !(z < M) begin // antihorario
                    x <= x - (y >> i);
                    y <= y + (x >> i);
                    z <= z - atan_val;
                end else begin // horario
                    x <= x + (y >> i);
                    y <= y - (x >> i);
                    z <= z + atan_val;
                end
            end
            
            // Redondeo al quitar G de guardia
            x_sal <= (x + 1) >> G_guard;
            y_sal <= (y + 1) >> G_guard;
            
            val_sal <= 1;
        end else if (!val_ent && val_sal) begin
            val_sal <= 0;
        end
    end

    function [31:0] atan32(input integer i);
        // Generada por modelo.py: atan(2^-i) en unidades de 2*pi/2^32.
        case (i)
            0: atan32 = 45986;
            1: atan32 = 22751;
            2: atan32 = 11376;
            3: atan32 = 5680;
            4: atan32 = 2840;
            5: atan32 = 1420;
            6: atan32 = 710;
            7: atan32 = 355;
            8: atan32 = 178;
            9: atan32 = 89;
            10: atan32 = 45;
            11: atan32 = 22;
            12: atan32 = 11;
            13: atan32 = 6;
            14: atan32 = 3;
            15: atan32 = 1;
            16: atan32 = 0;
            default: atan32 = 0;
        endcase
    endfunction
endmodule
