module costas #(parameter W=12, parameter GP=14, parameter GI=8)
  (
   input wire clk,
   input wire rst,
   input wire [W-1:0] qpsk,
   output reg [W+15:0] sal_i,
   output reg [W+15:0] sal_q,
   output reg [2*GP+GI-1:0] err
  );

  parameter N=32, P=12, A=16;
  reg [P-1:0] fcw_r;

  nco #(.N(N), .P(P), .A(A)) nco_i (
    .clk(clk),
    .rst(rst),
    .fcw(fcw_r),
    .pii(),
    .pis(),
    .pqc(),
    .pqs(),
    .sal_i(sal_i),
    .sal_q(sal_q)
  );

  reg [W-1:0] ent_cos, ent_sen;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      fcw_r <= 0;
    end else begin
      // Calcular los productos
      ent_cos <= qpsk * {P{fcw_r[P-1]}};
      ent_sen <= qpsk * {P{~fcw_r[P-1]}};

      // Calcular sal_i y sal_q
      sal_i <= {W+15:{ent_cos[W-1:0]+ent_sen[W-1:0]}, 16'b0};
      sal_q <= {W+15:{ent_cos[W-1:0]-ent_sen[W-1:0]}, 16'b0};

      // Calcular el error
      err <= (sal_i[W+15] ? sal_q : -sal_q) - qpsk[W-1] * (sal_q[W+15] ? sal_i : -sal_i);

      // Actualizar fcw_r
      fcw_r <= fcw_r + (err << GP) + {GP{err[GI-1]}};
    end
  end

endmodule
