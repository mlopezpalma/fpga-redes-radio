module fifo_ocupacion #(
  parameter W = 8,
  parameter AW = 4
) (
  input  wire wclk, rclk,
  input  wire wrst, rrst,
  output reg llena, vacia,
  output reg [W-1:0] dout,
  output reg valido,
  output reg ocup_l [AW-1:0],
  // escritura
  input  wire esc,
  input  wire din [W-1:0],
  input  wire lleno,
  // lectura
  input  wire lee,
  input  wire leer,
  input  wire llena_r
);

reg [AW+1:0] be, ge;
reg [AW+1:0] bl, gl;
reg [AW-1:0] ocup;
reg vacio;

// escritura
always @(posedge wclk or posedge wrst) begin
  if (wrst)
    be <= 0;
  else
    begin
      ge <= gray(be);
      llena <= lleno_si(ge, gl2);
      gl2 <= gl1;
      gl1 <= gl;
      be <= (be + lleno) % (2 << AW);
    end
end

// lectura
always @(posedge rclk or posedge rrst) begin
  if (rrst)
    begin
      bl <= 0;
      gl <= 0;
      ge1 <= 0;
      ge2 <= 0;
      valido <= 0;
      vacio <= 1;
      ocup_l <= 0;
    end
  else
    begin
      l <= lee && !vacio;
      if (l)
        dout <= mem[bl % (1 << AW)];
      bl <= (bl + l) % (2 << AW);
      gl <= gray(bl);
      vacio <= ge2 == gl2;
      ocup_l <= (de_gray(ge2) - bl) % (2 << AW);
      ge2 <= ge1;
      ge1 <= ge;
      valido <= l;
    end
end

// lleno_si
function bit lleno_si(bit g, bit gl);
  return g == gl ^ (3 << (AW-1));
endfunction

// ocupacion
function bit [AW-1:0] de_gray(bit [AW+1:0] g);
  reg [AW:0] b;
  for (int i = AW; i >= 0; i--)
    b[i] <= g & (1 << i);
  return {b[AW], ~b[AW]} ^ b;
endfunction

// memoria
reg [W-1:0] mem [(1 << AW) - 1 : 0];

endmodule
