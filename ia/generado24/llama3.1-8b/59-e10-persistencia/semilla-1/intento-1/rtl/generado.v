module persistencia #(parameter K = 3) (
  input  clk,
  input  rst,
  input  [1:0] val,
  output reg [1:0] val_sal,
  output reg alarma,
  output reg [1:0] tipo
);

reg [1:0] clase;
reg [K-1:0] n;

always @(posedge clk)
begin
  if (rst)
    begin
      clase <= 'b0;
      n <= {K{1'b0}};
      alarma <= 1'b0;
      tipo <= 'b0;
    end
  else
    begin
      clase <= val;
      n <= (n == K-1'd1) ? {K-2{1'b0}, 1'b1} : (clase != clase_previo) ? 1'd1 : n + 1'd1;
      alarma <= (n == K-1'd1 && clase != 'b0) ? 1'b1 : 1'b0;
      tipo <= (n == K-1'd1 && clase != 'b0) ? clase : tipo;
    end
end

always_comb
begin
  clase_previo = clase;
end

endmodule
