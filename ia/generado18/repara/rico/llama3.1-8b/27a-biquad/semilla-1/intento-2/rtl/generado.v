module biquad #(
    parameter W = 16,
    parameter C = 18
) (
    input clk, // Reloj
    input rst, // Reset
    input val_ent, // Valor en la entrada
    input [W-1:0] x, // Entrada
    output reg [W-1:0] y, // Salida
    output reg desb, // Desborde
    input modo, // Modo de redondeo (0 = al más cercano, 1 = truncando hacia cero)
    input sat, // Saturación (1 = satura, 0 = da la vuelta)
    input re // Realimentación del error (0 = no, 1 = sí)
);

// Coeficientes
reg [C-2:0] b0, b1, b2;
reg [C-2:0] a1, a2;

// Estado de la salida
reg [W+C+3:0] s;

// Saturación y redondeo
reg [C-2:0] e;

// Redondeo
always @(posedge clk)
begin
    if (rst == 1) begin
        b0 <= 'd0;
        b1 <= 'd0;
        b2 <= 'd0;
        a1 <= 'd0;
        a2 <= 'd0;
        s <= 'd0;
        e <= 'd0;
        y <= 'd0;
        desb <= 0;
    end else if (val_ent == 1) begin
        y <= x;
        desb <= 0;
        if (re == 1) begin
            e <= s[C-2:0] - {a1[C-2], a2[C-2]} * s[C-1:C-2];
        end else begin
            e <= 'd0;
        end
    end else begin
        // Calculo de la salida con forma directa I
        y <= b0*x + b1*x[1] + b2*x[2] - a1*y[1] - a2*y[2];
        
        // Saturación y redondeo
        if (sat == 1) begin
            s[C-2:0] <= y[C-2:0];
            if (e != 0) begin
                s[C-1:C-2] <= e;
            end else begin
                s[C-1:C-2] <= 'd0;
            end
        end else begin
            s[C-2:0] <= y[C-2:0];
            if (e != 0) begin
                s[C-1:C-2] <= e;
            end else begin
                s[C-1:C-2] <= 'd0;
            end
        end
        
        // Redondeo
        case (modo)
            0:
                y[W-1:W-C+2] <= {s[W+C+3:W+C+2], s[W+C+1:W+C]};
            1:
                y[W-1:W-C+2] <= s[W+C+3:W+C+2];
        endcase
        
        // Realimentación del error
        if (re == 1) begin
            a1[C-2:0] <= e;
            a2[C-2:0] <= 'd0;
        end else begin
            a1[C-2:0] <= 'd0;
            a2[C-2:0] <= 'd0;
        end
        
        // Actualización de los coeficientes
        b0[C-2:0] <= sat ? s[W+C+3:W+C+2] : s[W+C+1:W+C];
        b1[C-2:0] <= sat ? s[W+C+5:W+C+4] : s[W+C+3:W+C+2];
        b2[C-2:0] <= sat ? s[W+C+7:W+C+6] : s[W+C+5:W+C+4];
        
        // Desborde
        if (s[W+C+3:W+C+2] != 0) begin
            desb <= 1;
            s[W+C+3:W+C+2] <= 'd0;
        end else begin
            desb <= 0;
        end
        
        // Limitar los coeficientes a su rango permitido
        if (a1[C-2:0] > 16'h7fff) begin
            a1[C-2:0] <= 16'h7fff;
        end else if (a1[C-2:0] < -16'h8000) begin
            a1[C-2:0] <= -16'h8000;
        end
        
        if (b1[C-2:0] > 16'h7fff) begin
            b1[C-2:0] <= 16'h7fff;
        end else if (b1[C-2:0] < -16'h8000) begin
            b1[C-2:0] <= -16'h8000;
        end
        
    end
end

// Registros
reg [C-2:0] reg_b0, reg_b1, reg_b2;
reg [C-2:0] reg_a1, reg_a2;

always @(posedge clk)
begin
    if (rst == 1) begin
        reg_b0 <= 'd0;
        reg_b1 <= 'd0;
        reg_b2 <= 'd0;
        reg_a1 <= 'd0;
        reg_a2 <= 'd0;
    end else begin
        reg_b0 <= b0;
        reg_b1 <= b1;
        reg_b2 <= b2;
        reg_a1 <= a1;
        reg_a2 <= a2;
    end
end

// Inicialización de los coeficientes
always @(posedge clk)
begin
    if (rst == 1) begin
        b0[C-2:0] <= 'd0;
        b1[C-2:0] <= 'd0;
        b2[C-2:0] <= 'd0;
        a1[C-2:0] <= 'd0;
        a2[C-2:0] <= 'd0;
    end else begin
        b0[C-2:0] <= reg_b0;
        b1[C-2:0] <= reg_b1;
        b2[C-2:0] <= reg_b2;
        a1[C-2:0] <= reg_a1;
        a2[C-2:0] <= reg_a2;
    end
end

endmodule
