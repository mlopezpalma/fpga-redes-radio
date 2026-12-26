module mac_sesgo (
    input clk,
    input rst,
    input val,
    input primero,
    input ultimo,
    input [7:0] a,
    input [7:0] w1,
    input [7:0] w2,
    input signed [WA-1:0] sesgo1,
    input signed [WA-1:0] sesgo2,
    input [4:0] desp,
    input relu,
    output reg y1,
    output reg y2,
    output reg acc1,
    output reg acc2,
    output val_sal
);

wire signed [18+WA-1:0] k;
wire signed [35:0] p;

reg [17+NLOG-1:0] acc1_reg, acc2_reg;
reg [8:0] y1_reg, y2_reg;

always @(posedge clk) begin
    if (rst) begin
        y1 <= 0;
        y2 <= 0;
        acc1 <= 0;
        acc2 <= 0;
    end else if (val && primero) begin
        // Em paquetar los pesos en la palabra empaquetada
        k <= (w1 << D) + w2;

        // Calcular el producto p
        p <= k * a;
    end else if (val && ultimo) begin
        // Separar el producto en S1 y S2
        wire signed [18:0] s2, s1;
        assign {s2, s1} = separa(p);

        // Sumar los productos al acumulador
        acc1 <= acc1_reg + s1;
        acc2 <= acc2_reg + s2;

        // Calcular el valor de salida y
        if (desp == 0) begin
            // Sin redondeo si desp = 0
            y1 <= p[35:28];
            y2 <= p[27:20];
        end else begin
            // Redondear hacia +∞ en el medio
            wire signed [8:0] r;
            assign r = (acc1 + ((1 << (desp-1)) if (desp != 0) else 0)) >> desp;
            assign y1 = max(r, -128);
            assign y2 = max(r, -128);

            // Aplicar la función de activación relu
            if (relu) begin
                y1 <= max(y1, 0);
                y2 <= max(y2, 0);
            end
        end

        // Actualizar las salidas con el sesgo
        acc1_reg <= acc1;
        acc2_reg <= acc2;

        // Activar la salida de validación
        val_sal <= 1'b1;
    end else begin
        // No hacer nada si no está en la etapa del producto escalar
        y1 <= 0;
        y2 <= 0;
        acc1 <= 0;
        acc2 <= 0;
        val_sal <= 1'b0;
    end
end

// Módulo separa para separar el producto empaquetado en S1 y S2
module separa (
    input signed [35:0] p,
    output wire signed [18:0] s2,
    output wire signed [17:0] s1
);
assign {s2, s1} = separa_ingenua(p);
endmodule

// Módulo separa_ingenua para separar el producto empaquetado en S1 y S2 sin corrección del préstamo
module separa_ingenua (
    input signed [35:0] p,
    output wire signed [18:0] s2,
    output wire signed [17:0] s1
);
assign {s2, s1} = p[27:20], p[35:28];
endmodule

// Módulo requant para requerir el valor de salida con redondeo hacia +∞ en el medio
module requant (
    input signed [17+NLOG-1:0] acc,
    input [4:0] desp,
    output wire signed [8:0] y
);
assign y = (acc + ((1 << (desp-1)) if (desp != 0) else 0)) >> desp;
endmodule

// Definir las constantes
parameter NLOG = 10;
parameter G = 7;
parameter WA = 17+NLOG;

parameter D = 18; // Desplazamiento de w1 dentro de la palabra empaquetada

// Definir el número de bits para el acumulador
parameter [4:0] nbits_acc = NLOG+17;

endmodule
