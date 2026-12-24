module ddc(
  input clk,
  input rst,
  input [WX-1:0] x,
  output reg signed [WM-1:0] y_i,
  output reg signed [WM-1:0] y_q
);

  // Módulo NCO (38a)
  module nco (
    input clk,
    input rst,
    input [31:0] fcw,
    output reg signed [WX-1:0] cos,
    output reg signed [WX-1:0] sen
  );
    reg signed [31:0] k;
    always @(posedge clk) begin
      if (rst) begin
        k <= 'b0;
      end else begin
        k <= k + fcw;
      end
    end

    assign cos = {k[WXM-1], k[WXM-2:WX]};
    assign sen = -(k[WXM-1], k[WXM-2:WX]);
  endmodule

  // Módulo CIC (24a)
  module cic_dec (
    input clk,
    input rst,
    input signed [WX-1:0] x,
    output reg signed [WM-1:0] y
  );
    reg signed [R-1:0] c;
    always @(posedge clk) begin
      if (rst) begin
        c <= 'b0;
      end else begin
        c <= {c[R-2:0], x[WXM-1]};
      end
    end

    assign y = {{WM{c[R-1]}}};
  endmodule

  // Módulo FIR (21a)
  module fir_ts (
    input clk,
    input rst,
    input signed [WX-1:0] x,
    output reg signed [WM-1:0] y
  );
    reg signed [NF-1:0] c;
    always @(posedge clk) begin
      if (rst) begin
        c <= 'b0;
      end else begin
        // Compensador de NF tomas, salida saturada a WM bits
        // La implementación real es más compleja y se omite aquí
        // para mantener la simplicidad del ejemplo
        c <= x[WXM-1:WM];
      end
    end

    assign y = {{WM{c[NF-1]}}};
  endmodule

  // Instancia de los módulos
  nco #(.N(32), .P(12), .A(16)) nco_inst(
    .clk(clk),
    .rst(rst),
    .fcw(fc_w),
    .cos(cos_n),
    .sen(sen_n)
  );

  reg signed [WM-1:0] mi, mq;
  assign mi = x * cos_n >> (WX + 15 - WM);
  assign mq = -(x * sen_n) >> (WX + 15 - WM);

  cic_dec cic_inst(
    .clk(clk),
    .rst(rst),
    .x(x),
    .y(y_cic)
  );

  fir_ts fir_inst(
    .clk(clk),
    .rst(rst),
    .x(x),
    .y(y_fir)
  );

  // Mezclador
  reg signed [WM-1:0] ci, cq;
  assign ci = cic_inst.y >> R;
  assign cq = cic_inst.y >> R;

  // FIR
  reg signed [WA-1:0] fi, fq;
  assign fi = fir_inst.y[1::2] << (NF - WM);
  assign fq = fir_inst.y[1::2] << (NF - WM);

  // Salidas
  assign y_i = mi + ci + fi;
  assign y_q = mq + cq + fq;

endmodule
