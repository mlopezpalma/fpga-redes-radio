module viterbi(
  input  wire             clk,
  input  wire             rst_n,
  input  wire [Q-1:0]     soft_in,
  input  wire [W-1:0]     metric_in,
  output reg [K-2:0][W-1:0] decision_out
);

parameter K = 7;
parameter Q = 3; // bits por símbolo
parameter W = 6; // bits de la métrica
parameter A = 4; // ancho de la BRAM

reg [K-1:0][Q-1:0] state; // estado actual
reg [K-2:0][W-1:0] metric[K]; // métricas en cada estado
reg [K-2:0] pen[K]; // penalizaciones en cada estado

// Generadores de código
wire [$clog2(K)-1:0] g0 = ($signed(soft_in[Q-1]) & (~soft_in[Q-2])) | ($signed(soft_in[Q-2]) & soft_in[Q-3]);
wire [$clog2(K)-1:0] g1 = ($signed(soft_in[Q-1]) & (soft_in[Q-2] & ~soft_in[Q-3]) | ($signed(soft_in[Q-2]) & (~soft_in[Q-1])));

// Cálculo de la métrica
assign metric[K-1][W-1:0] = lambda(metric_in, state[K-1], W);
for (genvar i = K-2; i >= 0; i=i-1) begin
  reg [W-1:0] temp_metric;
  assign temp_metric = lambda(metric_in, state[i], W) + pen[i];
  metric[i][W-1:0] <= temp_metric;
end

// Cálculo de la penalización
assign pen[0] = ~state[0][$clog2(K)-1];
for (genvar i = 1; i < K; i=i+1) begin
  assign pen[i] = (~state[i][$clog2(K)-1]) & state[i-1][$clog2(K)-1];
end

// Decodificación
reg [$clog2(64)-1:0] addr;
always @(posedge clk) begin
  if (rst_n == 0) begin
    addr <= 0;
    decision_out <= 0;
  end else begin
    // Lectura de la BRAM
    reg [W-1:0] temp_decision_out;
    assign temp_decision_out = ram_read(addr, W);
    decision_out <= {temp_decision_out[W-1], decision_out[K-3:0]};
    addr <= addr + 1;
  end
end

// Rastreo
reg [$clog2(K)-1:0] backtrack_addr;
always @(posedge clk) begin
  if (rst_n == 0) begin
    backtrack_addr <= 0;
  end else begin
    // Lectura de la BRAM
    reg [W-1:0] temp_metric_in;
    assign temp_metric_in = ram_read(backtrack_addr, W);
    metric[K-2][W-1:0] <= temp_metric_in;
    backtrack_addr <= backtrack_addr + 1;
  end
end

// Lambda función de métrica
function [W-1:0] lambda(input [W-1:0] in_metric, input [K-1:0] state, input [W-1:0] W);
  begin
    reg [$clog2(2**Q)-1:0] r;
    for (genvar i = 0; i < Q; i=i+1) begin
      if (state[K-1-i] == in_metric[W-1]) begin
        r[($clog2(2**Q)-1)-i] <= 1'b1;
      end else if (state[K-1-i] == ~in_metric[W-1]) begin
        r[($clog2(2**Q)-1)-i] <= 1'b0;
      end
    end
    lambda = $signed(r) * (~$signed(in_metric));
  end
end

// RAM de decisión
reg [W-1:0] ram_data [0:$pow2(A)-1];
always @(posedge clk) begin
  if (rst_n == 0) begin
    for (genvar i = 0; i < $pow2(A); i=i+1) begin
      ram_data[i] <= 0;
    end
  end else begin
    // Escritura en la RAM
    reg [$clog2($pow2(A))-1:0] addr_ram;
    assign addr_ram = addr[$clog2($pow2(A))-1:$clog2(A)];
    ram_data[addr_ram] <= metric[K-2];
  end
end

// Lectura de la RAM
reg [W-1:0] ram_read(input [$clog2($pow2(A))-1:0] addr, input [W-1:0] W);
assign ram_read = (metric[K-2] == W) ? metric[K-2] : 0;

endmodule
