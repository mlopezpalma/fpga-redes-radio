// FIR en forma transpuesta con coeficientes simétricos (21a), Verilog-2005.
// La misma entidad que rtl/fir_ts.v; los coeficientes se leen con $readmemh.

module fir_ts (
    input wire clk,
    input wire rst,
    input wire [15:0] x, // WX = 16
    input wire x_val,
    output reg [15:0] y, // WO = 16
    output reg y_val
);

localparam N = 41;
localparam WC = 18;
localparam FRAC = 17;
localparam WA = 34;
localparam SIMETRICO = 1;
localparam COEF = "fir_coef.hex";

// Coeficientes
reg [17:0] C [0:N-1];
initial begin
    $readmemh(COEF, C);
end

// Señales internas
reg [15:0] xr;
wire signed [34:0] p [0:(N+1)/2*SIMETRICO+N*(1-SIMETRICO)-1];
wire signed [33:0] s [0:N-1];

always @(posedge clk) begin
    if (rst) begin
        xr <= 0;
        // Inicializar p y s en bucles anónimos
        for (int k = 0; k < N+1; k = k + 1) begin : loop_p
            p[k] <= 0;
        end
        for (int k = 0; k < N; k = k + 1) begin : loop_s
            s[k] <= 0;
        end
        y_val <= 0;
    end else begin
        xr <= x;
        // Calcular p en bucle anónimo
        for (int k = 0; k < N+1; k = k + 1) begin : loop_p
            p[k] <= xr * C[k];
        end
        // Calcular s en bucle anónimo
        for (int k = 0; k < N; k = k + 1) begin : loop_s
            int j;
            if (k < (N+1)/2*SIMETRICO+N*(1-SIMETRICO)) j = k;
            else j = N - 1 - k;
            s[k] <= s[k+1] + p[j][33:0];
        end
        // Calcular y en bucle anónimo
        reg r = $signed({{WA{1'b0}}, {s[0][33:0]}});
        r = r >> (FRAC + 1);
        if (r > 2**15 - 1) y <= 2**15 - 1;
        else if (r < -2**15) y <= -2**15;
        else y <= r[15:0];
        y_val <= x_val;
    end
end

endmodule
