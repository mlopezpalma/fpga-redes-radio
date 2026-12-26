module horner8(
    input clk,
    input rst,
    input [W-1:0] val_ent,
    input [W-1:0] x,
    output reg signed [W-1:0] c0, c1, c2, c3, c4,
    output reg [F-1:0] val_sal,
    output reg signed [W-1:0] y
);

// Constantes
parameter W = 16;
parameter F = 15;

// Registros de entrada
reg signed [W-1:0] r_c0, r_c1, r_c2, r_c3, r_c4;
reg [F-1:0] r_val_sal;

// Registros de salida
reg signed [W-1:0] y_reg;

// Función combinacional para calcular el producto
function [2*W-1:0] producto;
    input [W-1:0] a, b;
    begin
        producto = (a << F) + b;
    end
endfunction

reg [8:0] contador;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        c0 <= 0;
        c1 <= 0;
        c2 <= 0;
        c3 <= 0;
        c4 <= 0;
        val_sal <= 0;
        y_reg <= 0;
        contador <= 0;
    end else begin
        // Paso 1: c0 + x*c1
        r_c0 <= (val_ent << F) + (c0 & ~(F-1)) + ((x << F) + c1);
        
        // Paso 2: r_c0 + x*r_c1
        r_c1 <= producto(r_c0, x);
        
        // Paso 3: r_c0 + x*r_c1
        r_c0 <= (r_c0 << F) + (r_c0 & ~(F-1)) + ((x << F) + c2);
        
        // Paso 4: r_c0 + x*r_c1
        r_c1 <= producto(r_c1, x);
        
        // Salida final
        y_reg <= (y_reg << F) + (y_reg & ~(F-1)) + ((x << F) + c3);
        
        // Valores de salida
        c0 <= r_c0;
        c1 <= r_c1;
        c2 <= 0; // No se utiliza en este diseño
        c3 <= 0; // No se utiliza en este diseño
        
        // Incrementar contador
        contador <= contador + 1;
        
        // Reset val_sal después de 9 ciclos y salida final
        if (contador == 10) begin
            val_sal <= 1;
            y <= y_reg;
            c4 <= r_c0;
            contador <= 0;
        end else if (contador == 8) begin
            val_sal <= 1;
        end
    end
end

endmodule
