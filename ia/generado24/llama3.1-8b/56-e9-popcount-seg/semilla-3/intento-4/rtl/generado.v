module popcount_seg #(parameter N=64, W=$clog2(N)+1) (
  input  wire clk,
  input  wire [N-1:0] x,

  output reg signed[W-1:0] c
);

  // Etapa 1: calcular cuatro popcount de N/4 bits y registrarlos
  reg signed[7:0] p0, p1, p2, p3;
  assign p0 = count_ones(x[15:0]);
  assign p1 = count_ones(x[31:16]);
  assign p2 = count_ones(x[47:32]);
  assign p3 = count_ones(x[63:48]);

  // Etapa 2: sumar los cuatro popcount y registrar la suma
  reg signed[W-1:0] sum;
  always @(posedge clk)
    begin
      sum <= p0 + p1 + p2 + p3;
      c <= sum;
    end

  function automatic integer count_ones (input [7:0] x);
    int i, cnt = 0;
    for (i=0; i<8; i++)
      if (x[i])
        cnt++;
    return cnt;
  endfunction

  function automatic integer count_ones (input [15:0] x);
    int i, cnt = 0;
    for (i=0; i<16; i++)
      if (x[i])
        cnt++;
    return cnt;
  endfunction

  function automatic integer count_ones (input [23:0] x);
    int i, cnt = 0;
    for (i=0; i<24; i++)
      if (x[i])
        cnt++;
    return cnt;
  endfunction

  function automatic integer count_ones (input [31:0] x);
    int i, cnt = 0;
    for (i=0; i<32; i++)
      if (x[i])
        cnt++;
    return cnt;
  endfunction

endmodule
