module ddc(
  input clk,
  input rst,
  input [WX-1:0] x,
  output reg signed [WM-1:0] y_i,
  output reg signed [WM-1:0] y_q
);

  // Módulo NCO (38a)
  nco #(.N(32), .P(12), .A(16)) nco_inst(
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .n(n),
    .p(p),
    .a(a)
  );

  // Módulo CIC (24a)
  cic_dec cic_inst(
    .clk(clk),
    .rst(rst),
    .x(x),
    .y(y),
    .r(r),
    .nc(nc)
  );

  // Módulo FIR (21a)
  fir_ts fir_inst(
    .clk(clk),
    .rst(rst),
    .x(x),
    .y(y),
    .n(n),
    .p(p),
    .a(a)
  );

  // Mezclador
  reg signed [WM-1:0] mi, mq;
  assign mi = x * nco_inst.cos >> (WX + 15 - WM);
  assign mq = -(x * nco_inst.sen) >> (WX + 15 - WM);

  // CIC
  reg signed [WM-1:0] ci, cq;
  assign ci = cic_inst.y >> r;
  assign cq = cic_inst.y >> r;

  // FIR
  reg signed [WA-1:0] fi, fq;
  assign fi = fir_inst.y[1::2] << (NF - WM);
  assign fq = fir_inst.y[1::2] << (NF - WM);

  // Salidas
  assign y_i = mi + ci + fi;
  assign y_q = mq + cq + fq;

  // Retraso de 3 ciclos para alinear con la fase
  reg [WM-1:0] y_i_prev, y_q_prev;
  always @(posedge clk) begin
    if (rst) begin
      y_i_prev <= 'b0;
      y_q_prev <= 'b0;
    end else begin
      y_i_prev <= y_i;
      y_q_prev <= y_q;
    end
  end

  // Redondeo a WM bits
  always @(posedge clk) begin
    if (rst) begin
      y_i <= 'b0;
      y_q <= 'b0;
    end else begin
      y_i <= {y_i_prev[WM-1:WM-WM], y_i_prev[WM-WM-1]};
      y_q <= {y_q_prev[WM-1:WM-WM], y_q_prev[WM-WM-1]};
    end
  end

endmodule
