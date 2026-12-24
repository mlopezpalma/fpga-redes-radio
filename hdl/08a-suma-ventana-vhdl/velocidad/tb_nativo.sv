// El mismo banco nativo en SystemVerilog, para medir Icarus.
module tb_nativo;
  parameter int CICLOS = 1000;
  logic clk = 0, rst = 0, ent_val = 0, sal_val;
  logic signed [11:0] x = 0;
  logic signed [14:0] y;
  suma_ventana u (.*);
  logic [15:0] lfsr = 16'hACE1;
  logic [31:0] chk = 0;
  initial begin
    rst = 1;
    for (int k = 0; k <= CICLOS + 1; k++) begin
      clk = 1;
      #5;
      if (sal_val === 1'b1) chk = chk + 32'(y);
      clk = 0;
      if (k == 1) rst = 0;
      if (k >= 1) begin
        lfsr = (lfsr >> 1) ^ (16'hB400 & {16{lfsr[0]}});
        x = lfsr[11:0];
        ent_val = lfsr[15] | lfsr[14];
      end
      #5;
    end
    $display("chk=%08X", chk);
    $finish;
  end
endmodule
