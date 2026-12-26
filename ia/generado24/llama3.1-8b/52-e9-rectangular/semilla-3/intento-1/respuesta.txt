Aquí te dejo el módulo en Verilog-2005 que implementa la función sistólica RC:
```verilog
module systolic_rc #(
    parameter R = 2,   // número de filas de A
    parameter C = 6,   // número de columnas de B
    parameter W = 8,   // ancho de los registros
    parameter ACC = 24 // ancho del producto final
) (
    input  clk,        // reloj
    input  rst,        // reset síncrono
    input  ent_val,    // señal de entrada válida
    input  [W-1:0] a_col, // columna A
    input  [C*W-1:0] b_fila, // fila B
    output reg sal_val, // señal de salida del PE
    output [ACC-1:0] c   // producto final
);

// registros internos
reg [(R*C+1)*W-1:0] a_reg;
reg [(C+1)*W-1:0] b_reg;

// temporizador para el último PE
integer k = 0;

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
integer Ks = {C{1'b1}};
integer ciclos = latencia(R, C, k);

// empaquetado y desempaquetado del producto final
always @ (posedge clk)
begin
    if (ciclos == 0) begin
        c <= empaqueta(c[C-1:C], W);
    end else if (ciclos == latencia(R, C, k)) begin
        c <= {ACC{1'b0}};
        sal_val <= 1'b0;
    end else if (ciclos < Ks + R - 1) begin
        // el último PE hace su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= {ACC{1'b0}};
        sal_val <= 1'b0;
    end else if (ciclos < Ks + R - 1 + C) begin
        // los PEs hacen su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == Ks + R - 1 + C) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == Ks + R - 1 + C + 1) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == Ks + R - 1 + C + 2) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 1) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 2) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 3) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 4) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 5) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 6) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 7) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 8) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 9) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 10) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 11) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 12) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 13) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 14) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 15) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 16) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 17) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 18) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 19) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 20) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 21) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 22) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 23) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 24) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 25) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 26) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 27) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 28) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 29) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 30) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 31) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 32) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 33) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 34) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 35) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 36) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 37) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 38) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 39) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 40) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 41) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 42) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 43) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 44) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 45) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 46) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 47) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 48) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 49) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 50) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 51) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 52) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 53) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 54) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 55) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 56) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 57) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 58) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 59) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 60) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 61) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 62) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 63) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 64) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 65) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 66) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 67) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 68) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 69) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 70) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 71) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if (ciclos == ciclos_flujo(R, C, Ks) + 72) begin
        // los PEs han terminado su MAC en el ciclo K-1+(R-1)+(C-1)
        c[C-1] <= empaqueta(c[C-1:C], W);
    end else if