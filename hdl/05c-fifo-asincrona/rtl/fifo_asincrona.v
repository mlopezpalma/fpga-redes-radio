// FIFO asíncrona de 2^AW palabras: escribe con wclk y lee con rclk. Cada
// dominio ve el puntero del otro en código Gray, tras dos biestables.
module fifo_asincrona #(
  parameter W  = 8,            // bits por palabra
  parameter AW = 4             // bits de dirección (AW >= 2)
) (
  input  wire         wclk,
  input  wire         wrst,
  input  wire         esc,
  input  wire [W-1:0] din,
  output reg          llena,
  input  wire         rclk,
  input  wire         rrst,
  input  wire         lee,
  output reg  [W-1:0] dout,
  output reg          valido,
  output reg          vacia
);
  reg [W-1:0] mem [0:(1<<AW)-1];

  // ---- dominio de escritura (wclk)
  reg [AW:0] be, ge;                            // puntero binario y Gray
  (* ASYNC_REG = "TRUE" *) reg [AW:0] gl1, gl2; // Gray de lectura, sincronizado
  wire       e    = esc & ~llena;
  wire [AW:0] be_s = be + e;
  wire [AW:0] ge_s = be_s ^ (be_s >> 1);

  always @(posedge wclk)
    if (e)
      mem[be[AW-1:0]] <= din;

  always @(posedge wclk)
    if (wrst) begin
      be <= 0; ge <= 0; gl1 <= 0; gl2 <= 0; llena <= 1'b0;
    end else begin
      be  <= be_s;
      ge  <= ge_s;
      gl1 <= gl;
      gl2 <= gl1;
      // llena: el de lectura va una vuelta por detrás (dos bits altos al revés)
      llena <= (ge_s == {~gl2[AW:AW-1], gl2[AW-2:0]});
    end

  // ---- dominio de lectura (rclk)
  reg [AW:0] bl, gl;
  (* ASYNC_REG = "TRUE" *) reg [AW:0] ge1, ge2; // Gray de escritura, sincronizado
  wire        l    = lee & ~vacia;
  wire [AW:0] bl_s = bl + l;
  wire [AW:0] gl_s = bl_s ^ (bl_s >> 1);

  always @(posedge rclk)
    if (l)
      dout <= mem[bl[AW-1:0]];

  always @(posedge rclk)
    if (rrst) begin
      bl <= 0; gl <= 0; ge1 <= 0; ge2 <= 0; vacia <= 1'b1; valido <= 1'b0;
    end else begin
      bl     <= bl_s;
      gl     <= gl_s;
      ge1    <= ge;
      ge2    <= ge1;
      vacia  <= (gl_s == ge2);
      valido <= l;
    end
endmodule
