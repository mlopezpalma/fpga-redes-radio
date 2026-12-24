module cordic #(
  parameter W = 16,   // bits para x e y con signo
  parameter ITER = 16, // número de iteraciones del algoritmo CORDIC
  parameter G = 4    // bits de crecimiento y guarda en z
)(input clk,
     input rst,      // reset síncrono (apaga la validez)
     input [W-1:0] x_ent, // entrada x con signo de W bits
     input [W-1:0] y_ent, // entrada y con signo de W bits
     input [W+G-1:0] z_ent, // entrada z ángulo binario de W+G bits
     output logic val_sal, // validez (salida válida)
     output [W-2-G:0] x_sal, // salida x con signo de W-2-G bits
     output [W-2-G:0] y_sal, // salida y con signo de W-2-G bits
     output [W+G-1:0] z_sal  // salida z ángulo binario de W+G bits
);

logic val_ent;   // validez (entrada)
logic [W-1:0] x_reg, y_reg;    // registros para x e y con signo
logic [W+G-1:0] z_reg2;               // registro para z ángulo binario

always @(posedge clk) begin
  if (rst) begin       // reset síncrono: apaga la validez
    val_ent <= 1'b0;
  end else begin
    val_ent <= val_sal;   // valor anterior de la validez
  end
end

// Prerrotación de π si |z| ≥ π/2
always @(posedge clk) begin
  if (val_ent) begin
    if ((z_reg2 >> (W+G-1)) ^ (z_reg2 >> (W+G-2))) begin // |z| ≥ π/2: gira π
      x_reg <= -x_reg;
      y_reg <= -y_reg;
      z_reg2 <= z_reg2 ^ (1 << (W+G-1));
    end else if (z_reg2 >> (W+G-1)) begin  // a entero con signo
      z_reg2 <= z_reg2 - (1 << (W+G));
    end
  end
end

// Algoritmo CORDIC
always @(posedge clk) begin
  if (val_ent) begin
    for (int i = ITER-1; i >= 0; i--) begin // ITER iteraciones del algoritmo
      logic [W+G-2:0] a;   // atan(2^-i)
      assign a = {atan32(i)[31-G:0], G'(0)};
      if (z_reg2 >= 0) begin // antihorario
        x_reg <= x_reg - (y_reg >> i);
        y_reg <= y_reg + (x_reg >> i);
        z_reg2 <= z_reg2 - a;
      end else begin // horario
        x_reg <= x_reg + (y_reg >> i);
        y_reg <= y_reg - (x_reg >> i);
        z_reg2 <= z_reg2 + a;
      end
    end

    logic [W+G-1:0] medio;   // redondeo al quitar G
    assign medio = 1 << (G-1);

    val_sal <= 1'b1;          // salida válida
    x_sal <= (x_reg + medio) >> G;
    y_sal <= (y_reg + medio) >> G;
    z_sal <= (z_reg2 + medio) >> G;

  end else begin // no hay entrada válida: reset la salida
    val_ent <= 1'b0;          // valor anterior de la validez
    x_sal <= 0;
    y_sal <= 0;
    z_sal <= 0;
  end
end

// Registro de z ángulo binario para que los bits de crecimiento y guarda estén disponibles en el siguiente ciclo
always @(posedge clk) begin
  if (val_ent) begin
    z_reg2 <= z_reg;
  end else begin // no hay entrada válida: reset la salida
    z_reg2 <= 0;
  end
end

// Función atan32(i)
function logic [31-G:0] atan32(int i);
  case (i)
    0: atan32 = 'd0;   // atan(2^0) = 0
    default: begin
      atan32 = {atan32(i-1)[31-G:0], G'(0)};
    end
  endcase
endfunction

// Fin del módulo cordic
endmodule
