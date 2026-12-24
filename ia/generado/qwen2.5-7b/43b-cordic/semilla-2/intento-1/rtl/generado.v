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
    localparam G.guard = G + 2;
    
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
            x_sal <= (x + 1) >> G;
            y_sal <= (y + 1) >> G;
            
            val_sal <= 1;
        end else if (!val_ent && val_sal) begin
            val_sal <= 0;
        end
    end
endmodule

function [31:0] atan32(input integer i);
    // Generada por modelo.py: atan(2^-i) en unidades de 2*pi/2^32.
    case (i)
        0: atan32 = 32'd45986;
        1: atan32 = 32'd22751;
        2: atan32 = 32'd11376;
        3: atan32 = 32'd5680;
        4: atan32 = 32'd2840;
        5: atan32 = 32'd1420;
        6: atan32 = 32'd710;
        7: atan32 = 32'd355;
        8: atan32 = 32'd178;
        9: atan32 = 32'd89;
        10: atan32 = 32'd45;
        11: atan32 = 32'd22;
        12: atan32 = 32'd11;
        13: atan32 = 32'd6;
        14: atan32 = 32'd3;
        15: atan32 = 32'd1;
        16: atan32 = 32'd0;
        default: atan32 = 32'd0;
    endcase
endfunction
