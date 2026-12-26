module decisor_qam16(
    input clk,
    input rst,
    input signed [15:0] zi,
    input signed [15:0] zq,
    input unsigned [15:0] umbral,
    output reg signed [15:0] d_val,
    output reg signed [15:0] d
);

reg signed [15:0] hi_zi, lo_zi;
reg signed [15:0] hi_zq, lo_zq;

// Cuenta el número de ciclos para la latencia
reg [2:0] i_count;

always @(posedge clk) begin
  if (rst) begin
    d_val <= 16'd0;
    i_count <= 3'd0;
  end else begin
    // Incrementa el contador cada ciclo
    i_count <= i_count + 1;
    
    // Compara |zi| con umbral y asigna bit bajo
    lo_zi = zi < umbral;
    // Compara signo de zi y asigna bit alto
    hi_zi = zi[15];
    // Compara |zq| con umbral y asigna bit bajo
    lo_zq = zq < umbral;
    // Compara signo de zq y asigna bit alto
    hi_zq = zq[15];

    // Calcula valor del bit de salida (d_val) según reglas de decisión
    if (i_count == 2'd1) begin
      d_val <= 8 * hi_zi + 4 * lo_zi;
    end else if (i_count == 2'd2) begin
      d_val <= 16'd0;
      d <= 8 * hi_zq + 4 * lo_zq;
    end
  end
end

// Output para la señal de salida (d)
assign z_val = d_val;

endmodule
