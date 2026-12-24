module cordic #(
    parameter W = 16,
    parameter ITER = 16,
    parameter G = 4
) (
    input wire clk, rst,
    input wire val_ent,
    input wire signed [W-1:0] x_ent, y_ent,
    input wire [W-1:0] z_ent,
    output reg val_sal,
    output reg signed [W+G-1:0] x_sal, y_sal,
    output reg [W+G-1:0] z_sal
);

localparam MASCARA = (1 << W) - 1;
localparam AMPLITUD = (1 << (W - 1)) - 1;

reg signed [W+2:0] x, y, z;
reg [31:0] atan_val;
integer i;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_sal <= 0;
        x_sal <= 0;
        y_sal <= 0;
        z_sal <= 0;
        x <= 0;
        y <= 0;
        z <= 0;
        i <= 0;
    end else if (val_ent && !val_sal) begin
        val_sal <= 1;
        x <= x_ent;
        y <= y_ent;
        z <= z_ent;
        i <= 0;
    end else if (i < ITER) begin
        case ({z >> (W - 2), z >> (W - 3)})
            2'b00: atan_val = atan32(i);
            2'b01: atan_val = -atan32(i);
            2'b10: atan_val = atan32(i) + (1 << 31);
            2'b11: atan_val = -atan32(i) + (1 << 31);
        endcase
        if (z >= 0) begin // antihorario
            x <= x - (y >> i);
            y <= y + (x >> i);
            z <= z - atan_val;
        end else begin // horario
            x <= x + (y >> i);
            y <= y - (x >> i);
            z <= z + atan_val;
        end
        i <= i + 1;
    end else if (i == ITER) begin
        val_sal <= 0;
        x_sal <= x >> G;
        y_sal <= y >> G;
        z_sal <= (z >> G) & MASCARA;
    end
end

function [31:0] atan32(input integer i);
    // Implementación de la función atan32
    case (i)
        31: return 46948; // 32'd46948
        30: return 23574; // 32'd23574
        29: return 11818; // 32'd11818
        28: return 6022;  // 32'd6022
        27: return 3278;  // 32'd3278
        26: return 1940;  // 32'd1940
        25: return 1128;  // 32'd1128
        24: return 653;   // 32'd653
        23: return 379;   // 32'd379
        22: return 215;   // 32'd215
        21: return 120;   // 32'd120
        20: return 66;    // 32'd66
        19: return 37;    // 32'd37
        18: return 21;    // 32'd21
        17: return 12;    // 32'd12
        16: return 7;     // 32'd7
        15: return 4;     // 32'd4
        14: return 2;     // 32'd2
        13: return 1;     // 32'd1
        12: return -1;    // 32'd-1
        11: return -2;    // 32'd-2
        10: return -4;    // 32'd-4
         9: return -7;    // 32'd-7
         8: return -12;   // 32'd-12
         7: return -21;   // 32'd-21
         6: return -37;   // 32'd-37
         5: return -66;   // 32'd-66
         4: return -120;  // 32'd-120
         3: return -215;  // 32'd-215
         2: return -379;  // 32'd-379
         1: return -653;  // 32'd-653
         0: return -1128; // 32'd-1128
        default: return 0;
    endcase
endfunction

endmodule
