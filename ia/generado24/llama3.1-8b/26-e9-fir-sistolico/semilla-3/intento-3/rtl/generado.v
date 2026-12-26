module fir_sis #(
  parameter N = 21,
  parameter WX = 16,
  parameter WC = 18,
  parameter FRAC = 17,
  parameter WA = 34,
  parameter WO = 16,
  parameter COEF = "fir_coef.hex"
) (
  input wire clk,
  input wire rst, // alto
  input wire signed [WX-1:0] x,
  input wire x_val,
  output reg signed [WO-1:0] y,
  output reg y_val
);

reg signed [WA-1:0] linea[N+2]; // línea de retardo doble de la entrada
reg signed [WA-1:0] acc[N+2];
reg signed [WO-1:0] suma;

initial begin
  $readmemh(COEF, coef);
end

always @(posedge clk) begin
  if (rst) begin
    linea <= '{default_reg};
    acc <= '{default_reg};
    y <= 'b0;
    y_val <= 0;
  end else begin
    // actualizar línea de retardo
    linea[1] <= x;
    for (int i = N; i > 0; i--) begin
      linea[i+1] <= linea[i];
    end

    // calcular suma parcial por toma
    acc[0] <= coef[0] * linea[0];
    for (int i = 1; i < N; i++) begin
      acc[i] <= coef[i] * linea[i-1] + acc[i-1];
    end

    // calcular suma total y aplicar redondeo y saturación
    for (int i = 0; i < N; i++) begin
      if (acc[i] > ((1 << (WO-1)) - 1)) begin
        acc[i] <= ((1 << (WO-1)) - 1);
      end else if (acc[i] < -(1 << (WO-1))) begin
        acc[i] <= -(1 << (WO-1));
      end
    end

    // calcular suma final
    for (int i = 0; i < N; i++) begin
      suma <= signed'(suma) + signed'(acc[i]);
    end

    // actualizar salida
    y <= suma;
    y_val <= 1'b1; // siempre válida en este modelo
  end
end

// banco de soluciones
initial begin
  $dumpfile("fir_sis.vcd");
  $dumpvars(0, fir_sis);
  repeat (2000) begin
    // generar muestras aleatorias con huecos
    x <= $random(2**WX-1);
    x_val <= $random();
    #10; // espera para que el modelo tenga tiempo de procesar la muestra anterior
  end
end

// coeficientes del filtro
reg signed [WC-1:0] coef[N];

initial begin
  for (int i = 0; i < N; i++) begin
    coef[i] <= $readmemh(COEF, i*4+2);
  end
end

endmodule
