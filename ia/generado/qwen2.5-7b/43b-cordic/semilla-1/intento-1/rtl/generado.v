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
    atan32 = 32'd0; // Reemplazar con la implementación real
endfunction

endmodule

function [31:0] atan32(input integer i);
    // Implementación de la función atan32
    case (i)
        31: atan32 = 32'd46948;
        30: atan32 = 32'd23574;
        29: atan32 = 32'd11818;
        // ... resto de los casos
        default: atan32 = 32'd0;
    endcase
endfunction
