// Generado por modelo.py: coeficientes en Q1.15 (no editar)
function signed [15:0] coef(input integer k);
    case (k)
        0: coef = -16'sd42;
        1: coef = -16'sd177;
        2: coef = -16'sd406;
        3: coef = -16'sd352;
        4: coef = 16'sd669;
        5: coef = 16'sd2961;
        6: coef = 16'sd5846;
        7: coef = 16'sd7885;
        8: coef = 16'sd7885;
        9: coef = 16'sd5846;
        10: coef = 16'sd2961;
        11: coef = 16'sd669;
        12: coef = -16'sd352;
        13: coef = -16'sd406;
        14: coef = -16'sd177;
        15: coef = -16'sd42;
        default: coef = 16'sd0;
    endcase
endfunction
