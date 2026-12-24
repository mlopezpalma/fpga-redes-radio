module costas #(parameter W=12, GP=14, GI=8) (
  input clk,
  input rst,
  input [W-1:0] ent_cos,
  input [W-1:0] ent_sen,
  output reg [W+15:0] sal_i,
  output reg [W+15:0] sal_q,
  output reg err,
  output reg [GI-1:0] frec
);

reg [16-1:0] fcw_r;
reg [W-1:0] pqs, pqc, pis;

nco #(parameter N=32, P=12, A=16) nco_inst (
  .clk(clk),
  .rst(rst),
  .fcw(fcw_r),
  .sample(sample_i)
);

// Reset síncrono
always @(posedge clk or posedge rst) begin
  if (rst) begin
    sal_i <= 'b0;
    sal_q <= 'b0;
    err <= 'b0;
    frec <= 'b0;
  end else begin
    // Etapa 1: productos ent·cos y ent·sen
    pqs = ent_cos << W;
    pqc = -ent_sen << W;
    pis = pqs + pqc;

    // Etapa 2: selección de bits
    sal_i <= (pis)[W+15:15];
    sal_q <= (pqc)[W+15:15];

    // Etapa 3: cálculo de error
    err <= sgn(sal_i) * sal_q - qpsk * sgn(sal_q) * sal_i;

    // Etapa 4: actualización del frec y fcw
    freq <= freq + err << GI;
    fcw_r <= fcw0 + (err << GP);
  end
end

// Símbolo sgn(0)
function reg [1:0] sgn(input reg [W-1:0] x);
  if (x == 'b0) begin
    return 2'b1;
  end else begin
    return 2'b0;
  end
endfunction

endmodule
