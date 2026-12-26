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
    .s(s_out[0]),
    .c(c_out)
);

// Redondeo y latencia
reg signed [(W+1):0] s_out [LATENCIA-1:0];
wire signed [(W+1):0] c_out;

always @(posedge clk) begin
    if (rst) begin
        for (genvar i = 0; i < LATENCIA; ++i)
            s_out[i] <= 'b0;
    end else begin
        {c_out} <= 'b0;
        for (genvar i = 0; i < LATENCIA-1; ++i) begin
            s_out[i+1] <= s_out[i];
        end
        s_out[0] <= c_out;
    end
end

// Calculo de la salida modulada
reg signed [(W+1):0] m;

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
