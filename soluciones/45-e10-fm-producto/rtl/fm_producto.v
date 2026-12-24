// Discriminador de FM por producto cruzado: I[n-1]·Q[n] - Q[n-1]·I[n].
// Vale |z|²·sen Δφ: dos multiplicadores, sin arcotangente ni división.
module fm_producto #(
  parameter W = 16
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] i_ent,
  input  wire signed [W-1:0] q_ent,
  output reg                 val_sal,
  output reg  signed [W:0]   frec      // c / 2^(W-1)
);
  // etapa 1: muestra actual y anterior
  reg signed [W-1:0] ic, qc, ip, qp;
  reg                v1;
  always @(posedge clk) begin
    if (rst) begin
      ic <= 0; qc <= 0; ip <= 0; qp <= 0;
    end else if (val_ent) begin
      ic <= i_ent; qc <= q_ent;
      ip <= ic;    qp <= qc;
    end
    v1 <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: los dos productos (dos DSP)
  reg signed [2*W-1:0] p1, p2;
  reg                  v2;
  always @(posedge clk) begin
    if (v1) begin
      p1 <= ip * qc;
      p2 <= qp * ic;
    end
    v2 <= rst ? 1'b0 : v1;
  end

  // etapa 3: la resta y el escalado
  wire signed [2*W:0] c = p1 - p2;
  always @(posedge clk) begin
    frec    <= c >>> (W - 1);
    val_sal <= rst ? 1'b0 : v2;
  end
endmodule
