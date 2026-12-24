module cic_dec(
    input  clk,
    input  rst,
    input  [WIN-1:0] x,       // entrada con signo de WIN bits
    input  x_val,              // señal de validación de la entrada
    output reg [WOUT-1:0] y,   // salida con signo de WOUT bits
    output reg y_val           // señal de validación de la salida
);

parameter R = 16;
parameter N = 4;
parameter M = 1;
parameter WIN = 16;
parameter WOUT = 16;

reg [WIN+N*$clog2(R*M)-1:0] ig;   // registro de integradores segmentados (ig_j suma el valor anterior)
reg [$clog2(R*M):0] cnt;          // contador de muestras válidas
reg [$clog2(R*M):0] peine[N];     // registros de retardo M a la tasa baja por peine

always @(posedge clk or posedge rst) begin
    if (rst) begin
        ig <= 0;
        cnt <= 0;
        for (int i = 0; i < N; i++) begin
            peine[i] <= 0;
        end
        y_val <= 0;
    end else begin
        // actualiza el contador de muestras válidas
        if (x_val)
            cnt <= cnt + 1;

        // actualiza los registros de integradores segmentados
        for (int i = N-1; i >= 0; i--) begin
            ig[$clog2(R*M)+i*WOUT+:$clog2(R*M)+(i+1)*WOUT-1] <=
                ig[$clog2(R*M)+i*WOUT+:$clog2(R*M)+(i+1)*WOUT-1] + ig[$clog2(R*M)+(i+1)*WOUT+:$clog2(R*M)+i*WOUT-1];
        end

        // actualiza los registros de retardo M a la tasa baja por peine
        for (int i = N-1; i >= 0; i--) begin
            if (x_val)
                peine[i] <= cnt + R*M - (cnt + R*M) % (R*M);
        end

        // actualiza la salida y la señal de validación
        if (x_val && cnt == R) begin
            y <= ig[$clog2(R*M)-WOUT+:$clog2(R*M)];
            y_val <= 1;
        end else begin
            y <= 0;
            y_val <= 0;
        end
    end
end

// peines de retardo M a la tasa baja por etapa
generate
for (genvar i = N-1; i >= 0; i--) begin: peine_i
    reg [$clog2(R*M):0] peine_reg;
    always @(posedge clk or posedge rst) begin
        if (rst)
            peine_reg <= 0;
        else if (x_val)
            peine_reg <= cnt + R*M - (cnt + R*M) % (R*M);
        peine[i] <= peine_reg;
    end
end
endgenerate

endmodule
