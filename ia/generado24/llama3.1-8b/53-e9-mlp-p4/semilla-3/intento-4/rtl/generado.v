// mlp_p4.v

module mlp_p4 (
  input clk,
  input rst,
  input ent_val,
  input [63:0] ent_dato, // 8 píxeles
  output listo,
  output val_sal,
  output reg [3:0] clase,
  output reg signed [31:0] punt
);

// Instancia de la red MLP
mlp mlp_inst (
  .clk(clk),
  .rst(rst),
  .ent_val(ent_val),
  .ent_dato(ent_dato),
  .listo(listo),
  .val_sal(val_sal),
  .clase(clase),
  .punt(punt)
);

endmodule

// mlp.v (instancia de la red MLP)

module mlp (
  input clk,
  input rst,
  input ent_val,
  input [63:0] ent_dato, // 8 píxeles
  output listo,
  output val_sal,
  output reg [3:0] clase,
  output reg signed [31:0] punt
);

// Instancia de la capa de entrada (no se necesita para P=4)
// input_capa mlp_inst (
//   .clk(clk),
//   .rst(rst),
//   .ent_val(ent_val),
//   .ent_dato(ent_dato),
//   .listo(listo)
// );

// Instancia de la capa oculta (no se necesita para P=4)
// hidden_capa mlp_inst (
//   .clk(clk),
//   .rst(rst),
//   .ent_val(ent_val),
//   .ent_dato(ent_dato),
//   .listo(listo)
// );

// Instancia de la capa de salida
output_capa mlp_inst (
  .clk(clk),
  .rst(rst),
  .ent_val(ent_val),
  .ent_dato(ent_dato),
  .listo(listo),
  .val_sal(val_sal),
  .clase(clase),
  .punt(punt)
);

endmodule

// output_capa.v (instancia de la capa de salida)

module output_capa (
  input clk,
  input rst,
  input ent_val,
  input [63:0] ent_dato, // 8 píxeles
  output listo,
  output val_sal,
  output reg [3:0] clase,
  output reg signed [31:0] punt
);

reg [31:0] w1[4];
reg [31:0] w2[4];
reg [31:0] b1;
reg [31:0] b2;

initial begin
  $readmemh("w1.hex", w1);
  $readmemh("w2.hex", w2);
  $readmemh("b1.hex", b1);
  $readmemh("b2.hex", b2);
end

always @(posedge clk) begin
  if (rst) begin
    listo <= '0;
    val_sal <= '0;
    clase <= '0;
    punt <= '0;
  end else if (ent_val) begin
    // Cálculo de la salida
    // ...
    // ...
  end
end

// Definición de la tarea read_hex
task read_hex(string filename, ref reg [31:0] arr);
  integer i, file;
  file = $fopen(filename, "r");
  for (i = 0; i < 4; i++) begin
    arr[i] = $fscanf(file, "%h", arr[i]);
  end
  $fclose(file);
endtask

// Carga de los pesos desde archivo hex
initial begin
  read_hex("w1.hex", w1[0]); // Utilizar el índice 0 para cargar el primer valor de la palabra
  read_hex("w2.hex", w2[0]); // Utilizar el índice 0 para cargar el primer valor de la palabra
  read_hex("b1.hex", b1); // No es necesario utilizar un índice ya que solo hay un valor en la palabra
  read_hex("b2.hex", b2); // No es necesario utilizar un índice ya que solo hay un valor en la palabra
end

endmodule
