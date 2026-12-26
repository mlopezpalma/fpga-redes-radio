module sistolico_ocup #(parameter N = 4, W = 8, ACC = 24)(clk, rst, ent_val, ent_pri, ent_ult,
    a_col[N * W - 1:0], b_fila[N * W - 1:0], sal_val, c[N * N * ACC - 1:0],
    total[31:0], utiles[31:0]);

input clk;
input rst;
input ent_val;
input [N-1:0] ent_pri;
input [N-1:0] ent_ult;
input [N * W - 1:0] a_col;
input [N * W - 1:0] b_fila;
output reg sal_val;
output [N * N * ACC - 1:0] c;
output wire total; // Cambiado de reg a wire
output wire utiles; // Cambiado de reg a wire

reg [W-1:0] signo_a[N];
reg [W-1:0] signo_b[N];
reg [(2 * W) + (ACC - 1):0] acum[N][N];

integer R;

always @(posedge clk)
begin
    if (rst)
    begin
        sal_val <= 0;
        total <= 0;
        utiles <= 0;
        for (int i = 0; i < N; i++)
            for (int j = 0; j < N; j++)
                acum[i][j] <= 0;
    end

    if (ent_val)
    begin
        sal_val <= 1'b1;

        // Actualizar signo del producto
        for (int k = ent_pri; k <= ent_ult; k++) 
            begin
                signo_a[k] <= a_col[(k * W) + (W - 1):k * W];
                signo_b[k] <= b_fila[(k * W) + (W - 1):k * W];
            end

        for (int i = 0; i < N; i++)
            begin
                for (int j = 0; j < N; j++)
                    begin
                        // Cálculo del producto
                        acum[i][j] <= ((signo_a[ent_pri] == signo_b[ent_pri]) ?
                                        (acum[i][j] + (a_col[(ent_pri * W) + (W - 1):ent_pri * W] *
                                            b_fila[(ent_pri * W) + (W - 1):ent_pri * W])) :
                                        ((-acum[i][j] + (-(a_col[(ent_pri * W) + (W - 1):ent_pri * W]) *
                                            -(b_fila[(ent_pri * W) + (W - 1):ent_pri * W])))));

                        // Actualizar total
                        if (i == ent_pri && j == ent_pri)
                            total <= total + acum[i][j];
                    end
            end

        // Calcular utiles en el último ciclo del flujo
        if (sal_val == 1'b1)
            begin
                for (int i = N - 1; i >= 0; i--)
                    begin
                        for (int j = N - 1; j >= 0; j--)
                            begin
                                // Calcular utiles para cada PE
                                if ((i == ent_pri && j == ent_pri) ||
                                    (i == ent_ult && j == ent_ult))
                                    utiles <= utiles + (ent_pri + 2 * (N - 1) + R);
                            end
                    end

                // Calcular ocupación en el último ciclo del flujo
                if ((ent_pri == N - 1 && ent_ult == N - 1))
                    begin
                        total <= total + (ent_pri / (ent_pri + 2 * (N - 1) + R));
                    end

                // Actualizar c con el resultado final
                for (int i = 0; i < N; i++)
                    begin
                        for (int j = 0; j < N; j++)
                            c[((((i)*(N))+(j))*(ACC))+((ACC)-1):(((i)*(N))+(j))*(ACC)] <= acum[i][j];
                    end

                sal_val <= 0;
            end
    end
end

reg R;

initial
begin
    R = 2; // registros fuera del array ideal: el de entrada del PE y el del producto
end

endmodule
