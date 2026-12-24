// Generado por modelo.py: atan(2^-i) en unidades de 2*pi/2^32.
function [31:0] atan32;
  input integer i;
  case (i)
     0: atan32 = 32'd536870912;
     1: atan32 = 32'd316933406;
     2: atan32 = 32'd167458907;
     3: atan32 = 32'd85004756;
     4: atan32 = 32'd42667331;
     5: atan32 = 32'd21354465;
     6: atan32 = 32'd10679838;
     7: atan32 = 32'd5340245;
     8: atan32 = 32'd2670163;
     9: atan32 = 32'd1335087;
    10: atan32 = 32'd667544;
    11: atan32 = 32'd333772;
    12: atan32 = 32'd166886;
    13: atan32 = 32'd83443;
    14: atan32 = 32'd41722;
    15: atan32 = 32'd20861;
    16: atan32 = 32'd10430;
    17: atan32 = 32'd5215;
    18: atan32 = 32'd2608;
    19: atan32 = 32'd1304;
    20: atan32 = 32'd652;
    21: atan32 = 32'd326;
    22: atan32 = 32'd163;
    23: atan32 = 32'd81;
    24: atan32 = 32'd41;
    25: atan32 = 32'd20;
    26: atan32 = 32'd10;
    27: atan32 = 32'd5;
    28: atan32 = 32'd3;
    29: atan32 = 32'd1;
    30: atan32 = 32'd1;
    31: atan32 = 32'd0;
    default: atan32 = 32'd0;
  endcase
endfunction
