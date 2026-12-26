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

logic [LN-1:0] signos[N];
logic [$clog2(N)-1:0] ciclo;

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
  assign signo = signos_modelo[N*i+i];
  assign signos[i] = signo;
end

logic [$clog2(N)-1:0] ultimos;

always @(posedge clk) begin
  if (rst) begin
    ultimos <= 0;
  end else begin
    if (val && (ciclo % N == N-1)) begin
      ultimos <= ciclo + LATENCIA - 1;
    end
  end
end

logic [W-1:0] signo;

always @(posedge clk) begin
  if (rst) begin
    signo <= 0;
  end else begin
    if (val && (ciclo % N == N-1)) begin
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

endmodule
