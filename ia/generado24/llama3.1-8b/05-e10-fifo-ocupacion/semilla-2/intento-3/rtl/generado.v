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
reg vacio;

// función gray
function bit [AW+1:0] gray(bit [AW+1:0] b);
  reg [AW+1:0] g;
  for (int i = AW; i >= 0; i--)
    g[i] <= b[i + 1] ^ b[i];
  return g;
endfunction

// función lleno_si
function bit lleno_si(bit g, bit gl);
  reg [AW-1:0] alto;
  alto = (3 << (AW - 1));
  return g == gl ^ alto;
endfunction

// función de_gray
function bit [AW-1:0] de_gray(bit [AW+1:0] g);
  reg [AW:0] b;
  for (int i = AW; i >= 0; i--)
    b[i] <= g & (1 << i);
  return {b[AW], ~b[AW]} ^ b;
endfunction

// registros de escritura
reg [AW+1:0] be_prev, ge_prev;
reg lleno_prev;

// registros de lectura
reg [AW+1:0] bl_prev, gl_prev;
reg lee_temp;

// memoria
reg [W-1:0] mem [(1 << AW) - 1 : 0];

always @(posedge wclk or posedge wrst) begin
  if (wrst)
    begin
      be <= 0;
      ge <= 0;
      llena <= 0;
    end
  else
    begin
      ge_prev <= gray(be);
      lleno_prev <= lleno;
      llena <= lleno_si(ge_prev, gl2);
      gl2 <= gl1;
      gl1 <= gl;
      be <= (be + lleno) % (2 << AW);
    end
end

always @(posedge rclk or posedge rrst) begin
  if (rrst)
    begin
      bl <= 0;
      gl <= 0;
      vacio <= 1;
      ocup_l <= 0;
    end
  else
    begin
      lee_temp <= lee && !vacio;
      if (lee_temp)
        dout <= mem[bl % (1 << AW)];
      bl <= (bl + lee_temp) % (2 << AW);
      gl <= gray(bl);
      vacio <= ge == gl;
      ocup_l <= de_gray(ge) - bl;
    end
end

// sincronización de los registros previos con el reloj de escritura y lectura respectivamente
always @(posedge wclk or posedge wrst)
  if (wrst || ~llenado_prev)
    begin
      be_prev <= 0;
      ge_prev <= 0;
      llena_prev <= 0;
    end
  else
    begin
      ge_prev <= gray(be);
      lleno_prev <= lleno;
      llena <= lleno_si(ge, gl2);
      gl2 <= gl1;
      gl1 <= gl;
      be <= (be + lleno) % (2 << AW);
    end

always @(posedge rclk or posedge rrst)
  if (rrst || ~lee_temp_prev)
    begin
      bl_prev <= 0;
      gl_prev <= 0;
      vacio <= 1;
      ocup_l <= 0;
    end
  else
    begin
      lee_temp_prev <= lee && !vacio;
      if (lee_temp_prev)
        dout <= mem[bl % (1 << AW)];
      bl <= (bl + lee_temp) % (2 << AW);
      gl <= gray(bl);
      vacio <= ge == gl;
      ocup_l <= de_gray(ge) - bl;
    end

endmodule
