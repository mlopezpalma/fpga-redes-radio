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
reg [W-1:0] q, a1, v1, r1, a2, v2, r2, c2;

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
      mem[aw] = nw;
    end

    if (lee == 1 && val == 0) begin
      q = mem[dir];
    end

    // Actualizar la cuenta y el valor de la cuenta
    c2 = v2 ? (c2 + 1) : c2;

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
    val_cuenta = v2;
    listo = r2;

    // Actualizar los valores de los registros
    if (v2 == 1) begin
      aw = a1;
      nw = c2;
    end
  end
end

// Registros para la escritura y lectura en curso
reg [W-1:0] aw, nw;

// Registro para el valor de la cuenta actual
reg val_cuenta_actual;

// Registro para saber si se está escribiendo o leyendo
reg vw;

always @(posedge clk) begin
  if (vw == 1) begin
    aw = a1;
    nw = c2;
  end

  // Actualizar el valor de la cuenta actual
  val_cuenta_actual = v2 ? (val_cuenta_actual + 1) : val_cuenta_actual;

  // Actualizar los registros para la siguiente iteración
  a1 = a2;
  v1 = v2;
  r1 = r2;
  a2 = a1;
  v2 = v1;
  r2 = r1;
end

initial begin
  aw = 0;
  nw = 0;
  vw = 0;
end

// Registro para saber si se está borrando
reg borrando;

always @(posedge clk) begin
  if (borrando == 1) begin
    ptr = (ptr + 1) % ((1<<B));
    if (ptr == ((1<<B)-1)) begin
      borrando = 0;
      vw = 1;
    end
  end

  // Actualizar el valor de la cuenta actual
  val_cuenta_actual = v2 ? (val_cuenta_actual + 1) : val_cuenta_actual;

  // Actualizar los registros para la siguiente iteración
  a1 = a2;
  v1 = v2;
  r1 = r2;
  a2 = a1;
  v2 = v1;
  r2 = r1;
end

// Registro para saber si se está listo
reg listo_actual;

always @(posedge clk) begin
  if (vw == 0 && val == 0) begin
    listo_actual = 1;
  end else begin
    listo_actual = 0;
  end
end

// Actualizar los registros para la siguiente iteración
cuenta = r2 ? c2 : cuenta;

listo = listo_actual ? 1 : 0;
val_cuenta = val_cuenta_actual ? 1 : 0;
