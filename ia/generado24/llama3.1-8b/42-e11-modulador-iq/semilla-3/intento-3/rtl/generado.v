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
generate
    for (genvar i = 0; i < LATENCIA; ++i) begin
        assign s_out[i] = s[(i+1)*W-1:(i)*W];
    end
endgenerate

// Calculo de la salida modulada
reg signed [(R-1):0] m;

always @(posedge clk) begin
    if (rst) begin
        m <= 'b0;
    end else begin
        for (genvar i = W-1; i >= 0; --i) begin
            m[i] <= ((signed'{i} * c_out[i+R]) - (signed'{q}[i] * s_out[0][i+W])) >> R;
        end
    end
end

// Salida modulada
assign y = m;

endmodule
