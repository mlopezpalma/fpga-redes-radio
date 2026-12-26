module correlador_binario(
  input clk,
  input rst,
  output logic val,
  output signed [B-1:0] x,
  output signed [W-1:0] y,
  output logic listo
);

parameter LN = 6;
parameter B = 8;
parameter W = B + LN + 1;

logic [$clog2(N)-1:0] ciclo;
logic [LN-1:0] signos[N];

always @(posedge clk) begin
  if (rst) begin
    ciclo <= 0;
    val <= 0;
    x <= 0;
  end else begin
    ciclo <= ciclo + 1;
  end
end

generate for (genvar i = 0; i < N; i++) begin
  logic signo;
  assign signo = (i == 0) ? 1'b1 : (signos_modelo[N*i+i] == 1'b1) ? 1'b1 : 1'b0;
  assign signos[i] = signo;
end

logic [$clog2(N)-1:0] ultimos;

always @(posedge clk) begin
  if (rst) begin
    ultimos <= 0;
  end else begin
    if ((ciclo % N == N-1) && val) begin
      ultimos <= ciclo + LATENCIA - 1;
    end
  end
end

logic [W-1:0] signo;

always @(posedge clk) begin
  if (rst) begin
    signo <= {LATENCIA'-1{1'b0}};
  end else begin
    if ((ciclo % N == N-1) && val) begin
      logic [$clog2(N)-1:0] offset;
      assign offset = LATENCIA'-1{1'b0};
      signo <= {signos[ciclo % N], offset};
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    y <= 0;
  end else begin
    if (val) begin
      logic [$clog2(N)-1:0] offset;
      assign offset = LATENCIA'-1{1'b0};
      y <= y + {x, offset} * signos[ciclo % N];
      listo <= 1;
    end else begin
      listo <= 0;
    end
  end
end

assign x = x_signed;

always_comb begin
  if (val) begin
    logic [$clog2(N)-1:0] offset;
    assign offset = LATENCIA'-1{1'b0};
    signos[ciclo % N] = {x[B-1], offset} >= 0 ? 1'b1 : 1'b0;
  end
end

assign y_signed = y;

always_comb begin
  if (val) begin
    logic [$clog2(N)-1:0] offset;
    assign offset = LATENCIA'-1{1'b0};
    y = {y[W-1], offset} + signos[ciclo % N] * {x, offset};
  end
end

assign listo = (val && ((ciclo % N == N-1) || (ciclo > ultimos)));

endmodule
