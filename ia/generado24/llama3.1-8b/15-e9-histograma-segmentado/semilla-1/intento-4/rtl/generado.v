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

reg [B-1:0] ptr;
reg [W-1:0] q, a1, v1, r1, a2, v2, r2, c2;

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
  end else begin
    if (val == 1) begin
      mem[ptr] = q;
      ptr = (ptr + 1) % ((1<<B));
    end

    if (lee == 1 && val == 0) begin
      q = mem[dir];
    end

    // Actualizar la cuenta y el valor de la cuenta
    c2 = v2 ? (c2 + 1) : c2;
    r2 = r2 | v2;

    // Actualizar los registros para la siguiente iteración
    a1 = a2;
    v1 = v2;
    r1 = r2;
    a2 = a1;
    v2 = v1;
    r2 = r1;

    // Actualizar el valor de la cuenta y el registro de escritura
  end

  // Actualizar los registros para la siguiente iteración
  cuenta = c2;
  val_cuenta = v2 ? 1 : 0;
  listo = r2 ? 1 : 0;
end
