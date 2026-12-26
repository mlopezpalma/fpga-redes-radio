module cic_int (
    input clk,
    input rst,
    input signed [WIN-1:0] x_val,
    output reg signed [WOUT-1:0] y_val
);

// Definición de parámetros
localparam R = 8;
localparam N = 3;
localparam M = 1;
localparam WIN = 16;
localparam WOUT = 16;

// Definición de constantes
localparam LATENCIA = N + 2;

// Definición de registros
reg signed [WIN-1:0] x_reg;
reg signed [B-1:0] dl [N-1:0];
reg signed [B-1:0] ig [N-1:0];

// Definición de función envuelve
function [B-1:0] envuelve (input signed [B-1:0] v);
    if (v >> (B - 1)) return v - (1 << B);
    else return v;
endfunction

// Comportamiento del módulo
always @(posedge clk) begin
    if (rst) begin
        x_reg <= 'b0;
        for (int i = 0; i < N; i++) begin
            dl[i] <= {default reg [B-1:0]};
        end
        for (int i = 0; i < N; i++) begin
            ig[i] <= {default reg [B-1:0]};
        end
    end else begin
        // Procesar nueva entrada
        x_reg <= x_val;

        for (int i = 0; i < N; i++) begin
            if (i == 0) begin
                dl[i] <= {x_reg[B-1:0], dl[i][B-1:1]};
            end else begin
                dl[i] <= {envuelve(x_reg - dl[i-1]), dl[i][B-1:1]};
            end
        end

        // Generar salidas
        for (int i = 0; i < R; i++) begin
            if (i == 0) begin
                ig[0] <= envuelve(x_reg + dl[0]);
            end else begin
                ig[0] <= envuelve(ig[0-1] + ig[0]);
            end

            for (int j = 1; j < N; j++) begin
                ig[j] <= envuelve(ig[j] + ig[j-1]);
            end

            // Escalar salida por ganancia
            y_val <= {ig[N-1][WOUT+SH-1:SH], ig[N-1][SH-1:0]};
        end
    end
end

// Definición del registro B y la ganancia SH
localparam B = WIN + N * $clog2(R*M);
localparam SH = N * $clog2(R*M) - $clog2(R);

endmodule
