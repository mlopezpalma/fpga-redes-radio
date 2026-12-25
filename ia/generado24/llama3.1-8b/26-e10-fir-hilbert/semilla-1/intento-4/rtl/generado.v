module fir_ts (
    input  clk,
    input  rst,
    input  [WX-1:0] x,
    output reg signed [WO-1:0] y_val,
    output reg signed [WO-1:0] y,
    output reg signed [WO-1:0] y_prev,
    output reg signed [WO-1:0] y_next
);

parameter N = 31;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 35;
parameter WO = 16;
parameter SIMETRICO = -1; // Antisimétrico, h_k = -h_(N-1-k)

reg signed [WA-1:0] c;
reg signed [FRAC-1:0] acc;
reg signed [WO-1:0] y_int;

always @(posedge clk) begin
    if (rst) begin
        y_val <= 0;
        y <= 0;
        y_prev <= 0;
        y_next <= 0;
        c <= {WA{1'b0}};
    end else begin
        // Cargar coeficientes desde archivo hex
        COEF = disena();

        // Calcular producto compartido
        acc <= (c[WA-1] * x + acc) << FRAC;

        // Calcular salida
        y_int <= SIMETRICO ? -(acc >> FRAC) : (acc >> FRAC);

        // Actualizar salidas
        if (y_int > 0) begin
            y_val <= y_int;
            y <= y_int;
            y_prev <= y_next;
            y_next <= y_int;
        end else begin
            y_val <= -y_int;
            y <= -y_int;
            y_prev <= y_next;
            y_next <= -y_int;
        end
    end
end

// Función para calcular coeficientes Hilbert
function signed [WA-1:0] disena();
    input N, frac;
    reg signed [WA-1:0] h;

    // Coeficientes Hilbert (calculados a mano)
    h = {-16'd1297, -16'd1013, -16'd784,  -16'd514,   16'd294,
         16'd164,   16'd104,   16'd64,     16'd40,      16'd24,
          16'd14,    16'd8,       16'd4,        16'd2,        16'd1};

    return h;
endfunction

// Leer coeficientes desde archivo hex
reg COEF;

initial begin
    // Inicializar coeficientes Hilbert a cero
    COEF = {WA{1'b0}};
end

endmodule
