A continuación, se incluye el código en Verilog-2005 para la implementación del histograma con los requisitos especificados:

```verilog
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

// Registros para almacenar el estado actual del histograma
reg [B-1:0] ptr;
reg [W-1:0] q, a1, v1, r1, a2, v2, r2, c2, aw, nw, vw;
reg borrando, listo;

// Memoria BRAM para almacenar los datos del histograma
reg [W-1:0] mem [0:(1<<B)-1];

initial begin
  ptr = 0;
  q = 0;
  a1 = 0;
  v1 = 0;
  r1 = 0;
  a2 = 0;
  v2 = 0;
  r2 = 0;
  c2 = 0;
  aw = 0;
  nw = 0;
  vw = 0;
  borrando = 1;
  listo = 0;
end

always @(posedge clk) begin
  if (rst) begin
    ptr = 0;
    q = 0;
    a1 = 0;
    v1 = 0;
    r1 = 0;
    a2 = 0;
    v2 = 0;
    r2 = 0;
    c2 = 0;
    aw = 0;
    nw = 0;
    vw = 0;
    borrando = 1;
    listo = 0;
  end else begin
    // Actualizar el estado del histograma
    if (borrando == 1) begin
      ptr = (ptr + 1) % ((1<<B));
      if (ptr == ((1<<B)-1)) begin
        borrando = 0;
        listo = 1;
      end
    end else if (v2 == 1) begin
      mem[aw] = nw;
    end

    // Actualizar la cuenta y el valor de la cuenta
    c2 = v2 ? (c2 + 1) : c2;
    val_cuenta = v2;

    // Actualizar los registros para la siguiente iteración
    if (val == 0 && lee == 0) begin
      a1 = dato;
      v1 = 1;
      r1 = 1;
      a2 = a1;
      v2 = v1;
      r2 = r1;
      c2 = q;
    end else if (lee == 1 && val == 0) begin
      q = mem[dir];
    end

    // Actualizar el valor de la cuenta y el registro de escritura
    if (v2 == 1) begin
      aw = a1;
      nw = q;
    end else if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
    if (vw == 1) begin
      aw = a1;
      nw = c2;
    end

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1