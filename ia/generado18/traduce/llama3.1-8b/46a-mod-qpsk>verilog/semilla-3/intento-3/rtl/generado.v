module mod_qpsk (
  input clk,
  input rst,
  input [1:0] d,
  output pide,
  output signed [15:0] i,
  output signed [15:0] q,
  output iq_val
);

parameter L = 4;           // muestras por símbolo

reg run, xv;
reg [3:0] ph;
wire [1:0] xi, xq;

function mapa(b);
input b;
output reg signed [1:0] result;
begin
  if (b == 1'b1) begin
    result = -2'd1;
  end else begin
    result = 2'd1;
  end
end

reg toma;
assign pide = toma;

always @(posedge clk)
begin
  if (rst == 1'b1) begin
    run <= 1'b0; ph <= 4'd0; xv <= 1'b0;
  end else begin
    run <= 1'b1; xv <= run;
    if (run == 1'b1) begin
      ph <= (ph == L-1 ? 4'd0 : ph + 1);
    end
  end
  toma <= run when (ph == 4'd0) else 1'b0;
  xi <= mapa(d[1]) when (toma == 1'b1) else {2{1'b0}};
  xq <= mapa(d[0]) when (toma == 1'b1) else {2{1'b0}};
end

wire [15:0] i_signed, q_signed;

reg [31:0] coef_addr;
reg [7:0] coef_data;

initial begin
  $readmemh("rrc_tx.hex", coef_data);
  for (coef_addr = 0; coef_addr < 256; coef_addr++) begin
    // Coeficientes del FIR
    u_i_coef.f_coef[coef_addr][31:24] <= coef_data[7:0];
    u_i_coef.f_coef[coef_addr][23:16] <= coef_data[15:8];
    u_i_coef.f_coef[coef_addr][15:8]  <= coef_data[23:16];
    u_i_coef.f_coef[coef_addr][7:0]   <= coef_data[31:24];

    // Coeficientes del FIR
    u_q_coef.f_coef[coef_addr][31:24] <= coef_data[7:0];
    u_q_coef.f_coef[coef_addr][23:16] <= coef_data[15:8];
    u_q_coef.f_coef[coef_addr][15:8]  <= coef_data[23:16];
    u_q_coef.f_coef[coef_addr][7:0]   <= coef_data[31:24];

    coef_addr++;
  end
end

// Instanciar FIRs
fir_ts #(
  .N(25),
  .WX(2),
  .WC(18),
  .FRAC(4),
  .WA(21),
  .WO(16),
  .SIMETRICO(1),
  .COEF("rrc_tx.hex")
) u_i_coef (
  .clk(clk),
  .rst(rst),
  .x(xi),
  .x_val(xv),
  .y(i_signed),
  .y_val(iq_val)
);

fir_ts #(
  .N(25),
  .WX(2),
  .WC(18),
  .FRAC(4),
  .WA(21),
  .WO(16),
  .SIMETRICO(1),
  .COEF("rrc_tx.hex")
) u_q_coef (
  .clk(clk),
  .rst(rst),
  .x(xq),
  .x_val(xv),
  .y(q_signed),
  .y_val(open)
);

// Convertir resultados de FIR a signed
assign i = i_signed;
assign q = q_signed;

endmodule

`define fir_ts u_i_coef
`define fir_ts u_q_coef
