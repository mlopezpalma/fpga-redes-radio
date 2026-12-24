// Ejercicio 15.9: 15a con un registro más entre la lectura y la suma.
// La escritura llega dos ciclos después de la lectura: hay que anticipar
// desde la suma en curso (distancia 1) y desde la última escritura
// (distancia 2, el choque en la propia BRAM).
module histograma #(
  parameter B = 10,
  parameter W = 18
) (
  input  wire         clk,
  input  wire         rst,
  input  wire         val,
  input  wire [B-1:0] dato,
  input  wire         lee,
  input  wire [B-1:0] dir,
  output reg  [W-1:0] cuenta,
  output reg          val_cuenta,  // cuenta es la de dir de tres ciclos antes
  output reg          listo
);
  localparam [W-1:0] MAX = {W{1'b1}};
  (* no_rw_check *)
  reg [W-1:0] mem [0:(1<<B)-1];

  reg         borrando;
  reg [B-1:0] ptr;
  reg [W-1:0] q;
  reg [B-1:0] a1, a2, aw;
  reg         v1, r1, v2, r2, vw;
  reg [W-1:0] c2, nw;              // cuenta vieja registrada; último valor escrito
  // etapa 2: suma con saturación (la escritura sale de aquí)
  wire [W-1:0] nuevo = (c2 == MAX) ? MAX : c2 + 1'b1;
  wire         we = borrando | v2;
  wire [B-1:0] wa = borrando ? ptr : a2;
  wire [W-1:0] wd = borrando ? {W{1'b0}} : nuevo;
  // etapa 1: la cuenta vieja, anticipada desde la etapa 2 o la última escritura
  wire [W-1:0] viejo = (we && wa == a1) ? wd : (vw && aw == a1) ? nw : q;
  wire [B-1:0] ra = val ? dato : dir;

  always @(posedge clk) begin
    q <= mem[ra];
    if (we)
      mem[wa] <= wd;
  end

  always @(posedge clk) begin
    a1 <= ra;
    v1 <= val & listo;
    r1 <= lee & ~val & listo;
    a2 <= a1;
    v2 <= v1;
    r2 <= r1;
    c2 <= viejo;
    aw <= wa;
    nw <= wd;
    vw <= we;
    cuenta     <= c2;
    val_cuenta <= r2;
    if (rst) begin
      borrando <= 1'b1;
      ptr      <= {B{1'b0}};
      listo    <= 1'b0;
      v1 <= 1'b0; r1 <= 1'b0; v2 <= 1'b0; r2 <= 1'b0; vw <= 1'b0;
      val_cuenta <= 1'b0;
    end else if (borrando) begin
      ptr <= ptr + 1'b1;
      if (&ptr) begin
        borrando <= 1'b0;
        listo    <= 1'b1;
      end
    end
  end
endmodule
