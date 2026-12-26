module systolic_rc #(
    parameter R = 2,   // número de filas de A
    parameter C = 6,   // número de columnas de B
    parameter W = 8,   // ancho de los registros
    parameter ACC = 24 // ancho del producto final
) (
    input  clk,        // reloj
    input  rst,        // reset síncrono
    input  ent_val,    // señal de entrada válida
    input  [R*(W-1)-1:0] a_col, // columna A
    input  [C*W-1:0] b_fila, // fila B
    output reg sal_val, // señal de salida del PE
    output [ACC-1:0] c   // producto final
);

// registros internos
reg [(R*C+1)*W-1:0] a_reg;
reg [(C+1)*W-1:0] b_reg;

integer k = 0;
integer Ks = {C{1'b1}};

always @ (posedge clk)
begin
    // reset síncrono
    if (rst == 1'b1) begin
        c <= {ACC{1'b0}};
        sal_val <= 1'b0;
    end else begin
        // lectura de las entradas
        a_reg[0] <= ent_val ? a_col : a_reg[0];
        b_reg[0] <= ent_val ? b_fila[C*W-1:C*W-W] : b_reg[0];

        // actualización del temporizador
        if (ent_val) begin
            k <= k + 1;
        end

        // calculo del producto
        if (k < C) begin
            // lectura de las entradas
            a_reg[k+1] <= {a_reg[k], a_col};
            b_reg[C-k] <= {b_fila[(C-1)*W:C*W-W], ent_val ? b_fila[0] : 0};

            // calculo del producto parcial
            if (k < R) begin
                c <= {c, (a_reg[k][R*k+W-1:R*k] * b_reg[C-k])};
            end else begin
                c <= {c, a_reg[R-1][W*(R-1)] * b_reg[0]};
            end

        // señal de salida del PE
        if (k == C-1) begin
            sal_val <= 1'b1;
        end

    end
end

// calculo de la latencia
always @ (posedge clk)
begin
    if (rst == 1'b1) begin
        c <= {ACC{1'b0}};
        sal_val <= 1'b0;
    end else if (k < C-1) begin
        // los PEs no han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        if (k == C-1) begin
            c[C-1] <= empaqueta(c[C-1:C], W);
        end
    end
end

// funciones de empaquetado y desempaquetado del producto final
function [ACC-1:0] empaqueta (input [W-1:0] v, input n);
    reg [ACC-1:0] r;
    int i;

    for (i = 0; i < n; i++) begin
        r[i * W + W - 1 : i * W] = v[(i-1) * W + W - 1 : i * W];
    end

    empaqueta = r;
endfunction

// funciones de desempaquetado del producto final
function [W-1:0] desempaqueta (input [ACC-1:0] v, input n);
    reg [W-1:0] r;
    int i;

    for (i = 0; i < n; i++) begin
        r[i] = v[i * W + W - 1 : i * W];
    end

    desempaqueta = r;
endfunction
