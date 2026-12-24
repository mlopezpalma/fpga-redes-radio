module fifo_asincrona (
  input wire wclk,
  input wire wrst,
  output reg esc,
  output reg [7:0] din,

  input wire rclk,
  input wire rrst,
  output reg lee,
  output reg [7:0] dout,

  output reg llena,
  output reg vacia
);

// Registros de escritura
reg [(AW+1):0] be_gray, ge_gray;
reg [(AW+1):0] gl1_gray, gl2_gray;

wire lleno_si = (be_gray == gl2_gray) ^ ((3 << (AW-1)) << (AW-1));

assign llena = lleno_si;

// Registros de lectura
reg [(AW+1):0] bl_gray, ge_gray_r;
reg [(AW+1):0] gl1_gray_r, gl2_gray_r;

wire vacio = (bl_gray == gl2_gray_r);

assign vacia = vacio;

// Punteros en binario y Gray registrados
reg [(AW+2):0] be_bin, ge_bin;
reg [(AW+2):0] gl_bin;

always @(posedge wclk)
begin
  if (!wrst)
    begin
      be_gray <= '0;
      ge_gray <= '0;
      gl1_gray <= '0;
      gl2_gray <= '0;
    end
  else
    begin
      be_gray <= (be_bin + esc) % ((1 << (AW+2)));
      ge_gray <= (ge_bin ^ (ge_bin >> 1));
      gl1_gray <= gl_bin;
      gl2_gray <= gl_bin;
    end
end

// Punteros Gray cruzando por dos biestables con ASYNC_REG = "TRUE"
reg [(AW+2):0] ge_bin1, ge_bin2;

always @(posedge wclk)
begin
  if (!wrst)
    begin
      ge_bin1 <= '0;
      ge_bin2 <= '0;
    end
  else
    begin
      ge_bin2 <= ge_bin1;
      ge_bin1 <= (ge_gray ^ (ge_gray >> 1));
    end
end

// Punteros Gray cruzando por dos biestables con ASYNC_REG = "TRUE"
reg [(AW+2):0] gl_bin1, gl_bin2;

always @(posedge wclk)
begin
  if (!wrst)
    begin
      gl_bin1 <= '0;
      gl_bin2 <= '0;
    end
  else
    begin
      gl_bin2 <= gl_bin1;
      gl_bin1 <= (gl_gray ^ (gl_gray >> 1));
    end
end

// Lectura y escritura de memoria
reg [(AW+1):0] be, bl;

always @(posedge wclk)
begin
  if (!wrst)
    begin
      be <= '0;
      gl <= '0;
    end
  else
    begin
      be <= (be + esc) % ((2 << (AW+1)));
      gl <= ge_bin;
    end
end

always @(posedge rclk)
begin
  if (!rrst)
    begin
      bl <= '0;
      gl_r <= '0;
    end
  else
    begin
      bl <= (bl + lee) % ((2 << (AW+1)));
      gl_r <= ge_bin;
    end
end

reg [(AW-1):0] dout_reg;

always @(posedge rclk)
begin
  if (!rrst)
    begin
      dout_reg <= '0;
      valido <= '0;
      vacio <= '1;
    end
  else
    begin
      if (bl_gray == gl2_gray_r) dout_reg <= mem[bl % ((1 << AW)] ;
      else dout_reg <= dout_reg;

      valido <= (bl_gray == gl2_gray_r);
      vacio <= !(bl_gray == gl2_gray_r);
    end
end

reg [(AW-1):0] din_reg;

always @(posedge wclk)
begin
  if (!wrst)
    begin
      din_reg <= '0;
    end
  else
    begin
      din_reg <= din;
    end
end

// Memoria de FIFO
reg [(AW+1):0] mem [((2 << (AW+1)) - 1) : 0];

always @(posedge wclk)
begin
  if (!wrst)
    begin
      for (int i = ((2 << (AW+1)) - 1); i >= 0; i--)
        begin
          mem[i] <= '0;
        end
    end
  else
    begin
      // Escribir en memoria de FIFO
      if (lleno_si)
        mem[be % ((2 << (AW+1)))] <= din_reg;

      // Actualizar punteros
      be_gray <= (be + esc) % ((2 << (AW+1)));
      ge_gray <= (ge_bin ^ (ge_bin >> 1));
    end
end

// Lleno si los dos bits altos son iguales pero el Gray no es igual a los dos bits altos invertidos
assign llena = lleno_si;

// Vacío si el Gray de la posición actual es igual al Gray del puntero de lectura
assign vacia = vacio;

// Salida de datos
assign dout = din_reg;

endmodule

