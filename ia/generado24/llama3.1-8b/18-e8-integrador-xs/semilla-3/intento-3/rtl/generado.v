module integrador_xs(
  input   clk,
  input   rst_sync,
  input   [W-1:0] x_signed,      // señal con signo
  input   x_val,
  input   resta,
  output  [A-1:0] y_signed,     // salida con signo
  output  sat                    // saturación simétrica en ±(2^(A−1) − 1)
);

// Definición de constantes para W y A
parameter W = 16;
parameter A = 20;

// Registros para la señal xs de W+1 bits (±x registrado)
reg signed [W+1:0] xs_reg;

// Saturación simétrica
wire sat_wire; // Cambiamos el nombre a sat_wire

// Comportamiento en función de los inputs
always @(posedge clk or posedge rst_sync) begin
  if (rst_sync) begin
    xs_reg <= {W{1'b0}};
    y_signed <= {A{1'b0}};
    sat_wire <= 1'b0; // Inicializamos a cero
  end else begin
    // Latencia de 2 ciclos entre x_val e y: xs_reg se actualiza un ciclo antes que y
    if (x_val && !rst_sync) begin
      xs_reg <= {{(W-1){xs_reg[W]}} ^ x_signed};
    end

    // Actualización de y cuando xs_reg está establecido
    if (!rst_sync && xs_reg[W+1]) begin
      y_signed <= xs_reg + (xs_reg >> W);
    end
  end
end

// Saturación simétrica en ±(2^(A−1) − 1)
always @* begin
  sat_wire = |y_signed;
end

// Asignamos el valor de sat_wire a la salida sat
assign sat = sat_wire;

endmodule
