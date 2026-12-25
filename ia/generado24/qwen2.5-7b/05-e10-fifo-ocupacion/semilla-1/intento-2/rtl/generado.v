module fifo_ocupacion #(
  parameter W = 8,
  parameter AW = 4
) (
  input wclk, wrst,
  input esc, din,
  output reg llena,
  
  input rclk, rrst,
  input lee,
  output reg [W-1:0] dout,
  output valido, vacia, ocup_l
);

  localparam D = 1 << AW;
  localparam M = 2 << AW;

  reg [AW:0] be, ge, gl1, gl2;
  
  reg [AW:0] bl, gl, ge1, ge2;
  wire valido;
  reg dout;
  wire vacia;
  reg [W-1:0] ocup_l;
  reg [D-1:0][W-1:0] mem;

  always @(posedge wclk or posedge wrst) begin
    if (wrst) begin
      be <= 0;
      ge <= 0;
      gl1 <= 0;
      gl2 <= 0;
      llena <= 0;
    end else begin
      reg e = esc & ~llena;
      if (e) mem[be % D] <= din;
      be <= (be + e) % M;
      ge <= gray(be);
      gl1 <= gl2;
      gl2 <= gl;
      llena <= ge == gl ^ 3 << (AW - 1);
    end
  end

  always @(posedge rclk or posedge rrst) begin
    if (rrst) begin
      bl <= 0;
      gl <= 0;
      ge1 <= 0;
      ge2 <= 0;
      vacia <= 1;
      valido <= 0;
      dout <= 32'b0;
      ocup_l <= 0;
    end else begin
      reg l = lee & ~vacia;
      if (l) mem[bl % D] <= dout;
      bl <= (bl + l) % M;
      gl <= gray(bl);
      ge1 <= ge2;
      ge2 <= ge;
      vacia <= gl == ge2;
      ocup_l <= de_gray(ge2) - bl;
      valido <= l;
    end
  end

  function [W-1:0] gray;
    input [AW:0] b;
    gray = b ^ (b >> 1);
  endfunction

  function reg [W-1:0] de_gray;
    input [AW:0] g;
    wire [AW:0] b;
    always @(*) begin
      b = 0;
      while (g) begin
        b ^= g;
        g >>= 1;
      end
      de_gray = b[W-1:0];
    end
  endfunction

  assign dout = mem[bl % D];

endmodule
