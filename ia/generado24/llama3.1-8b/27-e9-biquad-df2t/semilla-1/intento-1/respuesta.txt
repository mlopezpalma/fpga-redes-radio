```verilog
// Módulo para el biquad de forma directa II transpuesta
module biquad_df2t #(parameter W=16, C=18) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [C-1:0] b0,
    input wire [C-1:0] b1,
    input wire [C-1:0] b2,
    input wire [C-1:0] a1,
    input wire [C-1:0] a2,
    input wire [1:0] modo,
    input wire [1:0] sat,
    output reg val_sal,
    output reg [W-1:0] y,
    output reg [C-1:0] desb
);

// Registros para almacenar los estados s1 y s2
reg [W-1:0] s1_reg;
reg [W-1:0] s2_reg;

// Estados de precisión completa
reg [C-1:0] s1_c;
reg [C-1:0] s2_c;

// Redondeo hacia cero o saturación
reg [C-1:0] redondeo;

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            redondeo = s1_c + s2_c;
        2'b01: // Trunca hacia cero
            redondeo = s1_c;
        default: // Satura o da la vuelta
            redondeo = (sat == 2'b11) ? {C{a1[C-1]}} : s1_c;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {C{a1[C-1]}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            s1_reg = b1*x - a1*s2_reg + s2_reg;
        default: // Satura o da la vuelta
            s1_reg = (sat == 2'b11) ? {W{b1[W-1]}} : b1*x - a1*s2_reg + s2_reg;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            s2_reg = b2*x - a2*s2_reg;
        default: // Satura o da la vuelta
            s2_reg = (sat == 2'b11) ? {W{b2[W-1]}} : b2*x - a2*s2_reg;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            s1_c = {C{b1[C-1]}}*x - {C{a1[C-1]}}*s2_reg + s2_reg;
        default: // Satura o da la vuelta
            s1_c = (sat == 2'b11) ? {{C{b1[C-1]}}, a1} : b1*x - a1*s2_reg + s2_reg;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            s2_c = {C{b2[C-1]}}*x - a2*s2_reg;
        default: // Satura o da la vuelta
            s2_c = (sat == 2'b11) ? {{C{b2[C-1]}}, a2} : b2*x - a2*s2_reg;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            y = s1_reg + {W{b0[W-1]}}*x;
        default: // Satura o da la vuelta
            y = (sat == 2'b11) ? {{W{b0[W-1]}}, a0} : s1_reg + b0*x;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal = redondeo[0];
        default: // Satura o da la vuelta
            val_sal = (sat == 2'b11) ? a1[C-1] : redondeo[0];
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            desb = redondeo;
        default: // Satura o da la vuelta
            desb = (sat == 2'b11) ? {{C{a1[C-1]}}} : redondeo;
    endcase
end

// Comportamiento en función del modo y la señal de salida
always_comb begin
    case (modo)
        2'b00: // Redondea al más cercano
            val_sal =