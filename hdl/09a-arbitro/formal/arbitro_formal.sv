// Propiedades formales del árbitro (SymbiYosys): no se sintetiza.
module arbitro_formal #(parameter N = 4) (
  input wire         clk,
  input wire         rst,
  input wire [N-1:0] req                  // el resolvedor elige cualquier valor
);
  wire [N-1:0] gnt;
  arbitro #(.N(N)) dut (.clk(clk), .rst(rst), .req(req), .gnt(gnt));

  // Hipótesis: el primer ciclo es de reset; después, rst es libre.
  reg inicio = 1'b1;
  always @(posedge clk) inicio <= 1'b0;
  always @(*) if (inicio) assume (rst);

  // Lo que entró en el flanco anterior: gnt es la decisión sobre req_ant.
  reg [N-1:0] req_ant = 0;
  reg         rst_ant = 1'b1;
  always @(posedge clk) begin
    req_ant <= req;
    rst_ant <= rst;
  end
  wire vale = !inicio && !rst_ant;

  // P1: una concesión como mucho. P2: solo a quien pidió. P3: sin ciclos perdidos.
  always @(*) begin
    if (!inicio) assert ((gnt & (gnt - 1'b1)) == 0);
    if (vale) assert ((gnt & ~req_ant) == 0);
    if (vale) assert ((gnt != 0) == (req_ant != 0));
    if (rst_ant && !inicio) assert (gnt == 0);
  end

  // P4, equidad: flancos seguidos que cada uno lleva pidiendo sin ser servido.
  reg [3:0] espera [0:N-1];
  genvar i;
  generate
    for (i = 0; i < N; i = i + 1) begin : g
      initial espera[i] = 0;
      always @(posedge clk)
        if (rst || !vale || !req_ant[i] || gnt[i]) espera[i] <= 0;
        else if (espera[i] != 4'hf) espera[i] <= espera[i] + 1'b1;
      always @(*) assert (espera[i] <= N - 1);
      // la cota es justa: alguna traza llega a esperar N-1 flancos
      always @(*) cover (espera[i] == N - 1);
    end
  endgenerate
endmodule
