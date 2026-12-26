module divisor_dos_bits #(
  parameter W = 32
) (
  input clk,
  input rst,
  output reg ocupado,
  output [W-1:0] cociente,
  output [W-1:0] resto,
  output waitrequest,
  input [2:0] avs_address,
  input avs_read,
  input avs_write,
  input [31:0] avs_writedata,
  input [3:0] avs_byteenable,
  output reg signed [W-1:0] readdata
);

reg [W-1:0] dividendo, divisor;
reg [W-1:0] q, r;
reg [W-1:0] tray;

always @(posedge clk) begin
  if (rst) begin
    ocupado <= 0;
    cociente <= 2**W - 1;
    resto <= 0;
    dividendo <= 0;
    divisor <= 0;
    q <= 0;
    r <= 0;
  end else if (avs_address == 3 && avs_write) begin
    ocupado <= 1;
    cociente <= 0;
    resto <= 0;
    divisor <= avs_writedata & avs_byteenable;
    q <= dividendo;
    r <= 0;
    tray <= 0;
  end else if (avs_address == 4 && avs_read) begin
    readdata <= cociente;
  end else if (avs_address == 5 && avs_read) begin
    readdata <= resto;
  end else if (ocupado && avs_address != 3) begin
    r <= (r << 1) | q[W-1];
    q <= (q << 1) | ((r >= divisor) ? 1 : 0);
    if (r >= divisor) begin
      r <= (r - divisor) & ((1 << W) - 1);
    end else begin
      r <= r;
    end
    cociente <= q;
    resto <= r;
  end
end

always @(*) begin
  waitrequest = ocupado && avs_address in {2, 3, 4, 5} && !(avs_read || avs_write);
end

endmodule
