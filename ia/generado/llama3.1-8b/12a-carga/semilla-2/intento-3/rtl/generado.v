module carga (
  input rst,
  output reg [31:0] cuenta,
  output logic [W-1:0] x,
  output logic fin
);

parameter K = 4;
parameter W = 16;
parameter POLY = 16'hB400;
parameter CICLOS = 300;

logic [K*W-1:0] lfsr_state;
logic [W-1:0] a;
logic [W-1:0] x_reg;
logic en, fin;

// Contador de ciclos
always @(posedge rst or posedge clk) begin
  if (rst) begin
    cuenta <= 32'b0;
  end else begin
    cuenta <= cuenta + 1;
  end
end

// LFSR de Galois
generate
  for (genvar i = 0; i < K; i++) begin : lfsr_unit
    logic [W-1:0] l;
    logic [W-1:0] a_unit;

    // Generador de semilla
    always @(posedge rst or posedge clk) begin
      if (rst) begin
        l <= {W{1'b1}};
      end else begin
        l <= {l[W-2:0], l[W-1]^POLY[(i+1)%K]};
      end
    end

    // Actualización del LFSR
    logic en_unit;
    assign en_unit = (CICLOS == 0) || (cuenta != CICLOS);
    always @(posedge rst or posedge clk) begin
      if (en_unit) begin
        a_unit <= a_unit + ({W{l[i+1]}, l[i]} ^ l);
      end
    end

    // Conexión de los LFSRs entre sí
    assign x_reg[(i-1)*W+:W] = a_unit;
  end
endgenerate

// Salida del LFSR
assign x = x_reg[(K-1)*W+:W];

// Entrada de habilitación
logic en_unit;
always @(posedge rst or posedge clk) begin
  if (rst) begin
    en_unit <= 0;
  end else begin
    en_unit <= (CICLOS == 0) || (cuenta != CICLOS);
  end
end

// Fin del ciclo
always @(posedge rst or posedge clk) begin
  if (rst) begin
    fin <= 0;
  end else begin
    fin <= (CICLOS != 0 && cuenta == CICLOS);
  end
end

endmodule
