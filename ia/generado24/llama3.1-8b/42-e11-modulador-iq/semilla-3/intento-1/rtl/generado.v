// Módulo modulador_iq con el NCO de 43a
module modulador_iq #(parameter W=12) (
    input clk,
    input rst,
    input [W-1:0] fcw, // frecuencia de trabajo (31:0)
    input signed [W-1:0] i, q, // señales de entrada (una muestra por ciclo)
    output signed [(W+1):0] y  // salida modulada
);

// Instancia del NCO de hdl/43a-nco
nco_nco nco (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .len(W), // longitud de la señal de entrada (una muestra por ciclo)
    .s, c // salida del NCO (una muestra por ciclo)
);

// Redondeo y latencia
reg signed [(W+1):0] s_out [LATENCIA-1:0];
wire signed [(W+1):0] c_out;

assign {c_out} = c;
for (genvar i = 0; i < LATENCIA; ++i)
    assign s_out[i] = s[(i+1)*W-1:(i)*W];

// Calculo de la salida modulada
reg signed [(R-1):0] m;

always @(posedge clk) begin
    if (rst) begin
        m <= 'b0;
    end else begin
        m <= {m[W-1:0], 1'b0};
        for (genvar i = 0; i < W; ++i)
            m[i] <= ((signed'{i} * c_out[i+R]) - (signed'{q}[i] * s_out[0][i+W])) >> R;
    end
end

// Instancia del redondeo y la latencia de 42a
redondeo_y_latencia rl (
    .clk(clk),
    .rst(rst),
    .s(s_out[LATENCIA-1]),
    .c(c_out)
);

// Salida modulada
assign y = m;

endmodule

// Instancia del redondeo y la latencia de 42a
module redondeo_y_latencia (
    input clk,
    input rst,
    output signed [(W+1):0] s, // salida del NCO (una muestra por ciclo)
    output signed [(W+1):0] c // salida del NCO (una muestra por ciclo)
);

endmodule
