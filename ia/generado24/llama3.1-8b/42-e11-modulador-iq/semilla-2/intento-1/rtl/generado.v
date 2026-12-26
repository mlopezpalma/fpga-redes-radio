// Módulo modulador_iq
module modulador_iq(
    input  wire clk,
    input  wire rst,
    input  wire [31:0] fcw,
    input  wire signed [W-1:0] i,  // señal in-phase
    input  wire signed [W-1:0] q,  // señal cuadratura
    output reg signed [W+1:0] y   // salida modulada
);

// Instancia del NCO de hdl/43a-nco
NCO #( .WIDTH(W), .ROUND(R), .LATENCIA(LATENCIA) ) nco_i(
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .i(i),
    .q(q),
    .s(s),  // señal seno
    .c(c)   // señal coseno
);

// Redondeo y latencia para la salida modulada
reg signed [W+1:0] y_reg;
always @(posedge clk)
begin
    if (rst)
        y_reg <= 0;
    else
        y_reg <= ({(W+1){1'b0}} + (i * c - q * s) >> R);
end

// Salida modulada con signo de W+1 bits
assign y = y_reg;

endmodule
