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

always @(posedge clk) begin
  if (rst) begin
    d_val <= 16'd0;
  end else begin
    // Compara |zi| con umbral y asigna bit bajo
    lo_zi = zi < umbral;
    // Compara signo de zi y asigna bit alto
    hi_zi = zi[15];
    // Compara |zq| con umbral y asigna bit bajo
    lo_zq = zq < umbral;
    // Compara signo de zq y asigna bit alto
    hi_zq = zq[15];

    // Calcula valor del bit de salida (d_val) según reglas de decisión
    d_val <= 8 * hi_zi + 4 * lo_zi + 2 * hi_zq + lo_zq;
  end
end

// Registra el valor de d_val en el siguiente ciclo
always @(posedge clk) begin
  if (rst) begin
    d <= 16'd0;
  end else if (d_val != 16'd0) begin
    // Registra el valor de d_val en el siguiente ciclo
    d <= d_val;
  end
end

// Registra el valor de d en dos ciclos después de z_val
always @(posedge clk) begin
  if (rst) begin
    d[15:8] <= 16'd0;
    d[7:0] <= 16'd0;
  end else begin
    // Registra el valor de d en dos ciclos después de z_val
    if (d_val != 16'd0 && i_count == LATENCIA) begin
      d[15:8] <= d_val[15:8];
      d[7:0] <= d_val[7:0];
    end
  end
end

// Cuenta el número de ciclos para la latencia
reg [2:0] i_count;

always @(posedge clk) begin
  if (rst) begin
    i_count <= 3'd0;
  end else begin
    // Incrementa el contador cada ciclo
    i_count <= i_count + 1;
  end
end

// Output para la señal de salida
assign z_val = d_val;

endmodule
