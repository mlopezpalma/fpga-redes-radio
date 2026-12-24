// Ejercicio 15.10: 15a con lectura destructiva (la consulta deja la casilla a 0).
// Histograma de muestras de B bits en una BRAM de 2^B palabras de W bits.
// Cada muestra lee su casilla, le suma 1 (con saturación) y la reescribe
// un ciclo después: lectura, suma y escritura en flujo, una muestra por ciclo.
// Si la muestra siguiente cae en la casilla que se está escribiendo, la BRAM
// devuelve el valor viejo: el registro de anticipación da el nuevo.
module histograma #(
  parameter B = 10,   // bits de la muestra: 2^B casillas
  parameter W = 18    // bits de cada cuenta (1024 x 18 = un EBR de la ECP5)
) (
  input  wire         clk,
  input  wire         rst,         // borra las 2^B casillas, una por ciclo
  input  wire         val,         // dato es una muestra que hay que contar
  input  wire [B-1:0] dato,
  input  wire         lee,         // pide la cuenta de la casilla dir
  input  wire [B-1:0] dir,
  output reg  [W-1:0] cuenta,
  output reg          val_cuenta,  // cuenta es la de dir de dos ciclos antes
  output reg          listo        // 0 mientras borra
);
  localparam [W-1:0] MAX = {W{1'b1}};
  // en un choque de lectura y escritura da igual qué lea la BRAM: la
  // anticipación descarta q. El atributo se lo dice a yosys.
  (* no_rw_check *)
  reg [W-1:0] mem [0:(1<<B)-1];

  reg         borrando;
  reg [B-1:0] ptr;                 // casilla que se borra
  reg [W-1:0] q;                   // salida síncrona de la BRAM
  reg [B-1:0] a1;                  // casilla leída en el ciclo anterior
  reg         v1, r1;              // era una muestra / una lectura
  reg [B-1:0] aw;                  // última escritura: casilla,
  reg [W-1:0] nw;                  // valor
  reg         vw;                  // y si la hubo
  // etapa 1: el dato de la casilla, anticipado si se acaba de escribir
  wire         fwd   = vw && (aw == a1);
  wire [W-1:0] viejo = fwd ? nw : q;
  wire [W-1:0] nuevo = (viejo == MAX) ? MAX : viejo + 1'b1;
  // puerto de escritura: borrado, consulta (pone 0) o cuenta nueva
  wire         we = borrando | v1 | r1;
  wire [B-1:0] wa = borrando ? ptr : a1;
  wire [W-1:0] wd = (borrando | r1) ? {W{1'b0}} : nuevo;
  // puerto de lectura: la muestra tiene prioridad sobre la consulta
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
    aw <= wa;
    nw <= wd;
    vw <= we;
    cuenta     <= viejo;
    val_cuenta <= r1;
    if (rst) begin
      borrando <= 1'b1;
      ptr      <= {B{1'b0}};
      listo    <= 1'b0;
      v1 <= 1'b0; r1 <= 1'b0; vw <= 1'b0; val_cuenta <= 1'b0;
    end else if (borrando) begin
      ptr <= ptr + 1'b1;
      if (&ptr) begin
        borrando <= 1'b0;
        listo    <= 1'b1;
      end
    end
  end
endmodule
