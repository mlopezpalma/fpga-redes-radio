module histograma(
  input clk,
  input rst,
  input val,
  input [B-1:0] dato,
  input lee,
  input [B-1:0] dir,
  output reg [W-1:0] cuenta,
  output reg val_cuenta,
  output reg listo
);

  // Registros para anticipar lecturas y escrituras
  reg [B-1:0] ptr;
  reg borrando, ptr_ant, lee_ant, dir_ant;
  reg [W-1:0] cuenta_ant;

  // Registro de memoria (BRAM)
  reg [2**W-1:0] mem[2**B-1:0];

  initial begin
    ptr = 0;
    borrando = 0;
    listo = 0;
  end

  always @(posedge clk) begin
    if (rst == 1) begin
      ptr_ant = ptr;
      lee_ant = lee;
      dir_ant = dir;
      cuenta_ant = cuenta;
      borrando = 1;
      listo = 0;
    end else begin
      // Borrar casillas tras rst
      if (borrando == 1) begin
        mem[ptr] = 0;
        ptr = (ptr + 1) % (2**B);
        if (ptr == 2**B - 1)
          borrando = 0;
      end

      // Anticipar lecturas y escrituras
      if (val == 1 && lee_ant == 0) begin
        val_cuenta = 0;
        cuenta = cuenta_ant + 1;
        mem[dato] = cuenta;
      end else if (lee == 1 && val_ant == 0) begin
        listo = 1;
        val_cuenta = 1;
        cuenta = cuenta_ant;
      end

      // Actualizar antiguos valores de lectura y escritura
      ptr_ant = ptr;
      lee_ant = lee;
      dir_ant = dir;
    end
  end

  assign cuenta = (ptr == dato) ? mem[dato] : cuenta_ant;

endmodule
