module mlp_margen #(parameter N0=784, N1=32, N2=10, P=8, WA=32) (
  input  clk,
  input  rst,
  input  ent_val,
  input [N0-1:0] ent_dato,
  output listo,
  output [3:0] val_sal,
  output [3:0] clase,
  output [WA-1:0] punt
);

// Módulo de MLP base (53a)
wire [N2-1:0] z;

module mlp_mnist #(parameter N0=784, N1=32, N2=10) (
  input  clk,
  input  rst,
  input  ent_val,
  input [N0-1:0] ent_dato,
  output listo,
  output [3:0] val_sal,
  output [N2-1:0] z
);
  // Implementación del módulo de MLP base (53a)
  reg [N2-1:0] z_reg;
  always @(posedge clk) begin
    if (rst) begin
      z_reg <= '0;
    end else if (ent_val) begin
      z_reg <= {z[N2-2:0], 1'b0};
    end
  end

  assign listo = ~ent_val | ent_val & (~rst);
  assign val_sal = z_reg[3:0];
endmodule

// Módulo para obtener la segunda clase y el margen
reg [N2-1:0] orden[N2-1:0];
reg [N2-1:0] clase2;

always @(posedge clk) begin
  if (rst) begin
    orden <= '0;
    clase2 <= '0;
  end else if (ent_val) begin
    // Obtener la segunda clase y el margen
    orden <= {orden[N2-1:1], N2};
    for (int i = N2-1; i >= 0; i--) begin
      if (z[i] > z[orden[i]]) begin
        orden[i] <= i;
        clase2 <= z[i];
      end
    end
  end
end

// Obtener la salida de la segunda clase y el margen
assign val_sal = orden[N2-1:0];
assign clase = clase2[3:0];
assign punt = z_reg[val_sal] - clase2;

// Módulo para implementar la lógica de sincronización del reset
module rst_sync #(parameter WIDTH=32) (
  input  rst,
  output rst_sync
);
  reg [WIDTH-1:0] rst_sync_reg;
  
  always @(posedge clk) begin
    if (rst) begin
      rst_sync_reg <= '1;
    end else begin
      rst_sync_reg <= '0;
    end
  end
  
  assign rst_sync = rst_sync_reg[WIDTH-1];
endmodule

// Instanciar los módulos y conectarlos
mlp_mnist mlp_mnist_inst (
  .clk(clk),
  .rst(rst_sync.rst_sync),
  .ent_val(ent_val),
  .ent_dato(ent_dato),
  .listo(listo),
  .val_sal(val_sal),
  .z(z)
);

endmodule
