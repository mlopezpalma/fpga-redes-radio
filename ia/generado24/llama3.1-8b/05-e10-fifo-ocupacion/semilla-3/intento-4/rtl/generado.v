module fifo_ocupacion (
  // escritura
  input  wclk,
  input  wrst,
  output esc,
  output [7:0] din,
  output llena,

  // lectura
  input  rclk,
  input  rrst,
  output lee,
  output [7:0] dout,
  output valido,
  output vacia,

  // ocupación
  output reg [AW+1:0] occup_l
);

  parameter W = 8;
  parameter AW = 4;

  reg [W-1:0] mem [M-1:0];

  reg [AW-1:0] be, ge, gl1, gl2;
  reg llena_reg;

  reg [AW-1:0] bl, gl, ge1, ge2;
  reg valido_reg, vacia_reg;
  wire [7:0] dout_reg;

  // escritura
  always @(posedge wclk) begin
    if (~wrst) begin
      be <= '0;
      ge <= '0;
      gl1 <= '0;
      gl2 <= '0;
      llena_reg <= '0;
    end else begin
      reg esc_r = 0;
      reg [7:0] din_r;

      if (esc)
        din_r = din;

      be <= (~llenar) ? ((be + 1) mod M) : be;
      ge <= gray(be);
      gl2 <= gl1;
      gl1 <= gl;
      llena_reg <= lleno_si(gray(ge), gl2);

      if (llenar)
        mem[be % D] <= din_r;
    end
  end

  // lectura
  always @(posedge rclk) begin
    if (~rrst) begin
      bl <= '0;
      ge <= '0;
      ge1 <= '0;
      ge2 <= '0;
      valido_reg <= '0;
      vacia_reg <= '1;
      occup_l <= '0;
    end else begin
      reg lee_r = 0;

      if (lee)
        dout_reg <= mem[bl % D];

      bl <= (~leer) ? ((bl + 1) mod M) : bl;
      ge2 <= gray(bl);
      ge1 <= ge;
      valido_reg <= leer && !vacia;
      vacia_reg <= ~leer && (ge2 == gray(bl));
      occup_l <= de_gray(ge2) - bl % D;

      if (leer)
        dout <= dout_reg;
    end
  end

  // ocupación
  always @(posedge wclk or posedge rclk) begin
    if (~wrst || ~rrst)
      occup_l <= '0;
    else
      occup_l <= llena_reg ? be - bl % M : occup_l;
  end

  assign llena = llena_reg;
  assign vacia = vacia_reg;

  // funcion de Gray a binario
  function [AW-1:0] gray_to_bin;
    input [AW-1:0] g;
    reg [AW-1:0] b;

    begin
      b[0] = g[0];
      for (int i = 1; i < AW; i++)
        b[i] = g[i - 1] ^ g[i];

      gray_to_bin = b;
    end
  endfunction

  // funcion de binario a Gray
  function [AW-1:0] bin_to_gray;
    input [AW-1:0] b;
    reg [AW-1:0] g;

    begin
      g[0] = b[0];
      for (int i = 1; i < AW; i++)
        g[i] = b[i - 1] ^ b[i];

      bin_to_gray = g;
    end
  endfunction

  // funcion de lleno si
  function [AW-1:0] lleno_si;
    input [AW-1:0] g, gl;
    reg alto;

    begin
      alto = (3 << (AW - 1));   // los dos bits altos
      lleno_si = (~alto & (g == gl ^ alto));
    end
  endfunction

  function [AW+1:0] de_gray;
    input [AW-1:0] g;

    begin
      reg [AW+1:0] b;

      b[0] = g[0];
      for (int i = 1; i < AW; i++)
        b[i] = g[i - 1] ^ g[i];

      de_gray = b;
    end
  endfunction

endmodule
