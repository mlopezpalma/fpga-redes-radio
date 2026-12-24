// Decodificador TMDS de DVI 1.0 (figura 3-6 de la norma): reconoce los
// cuatro caracteres de control y, si no lo es, deshace la inversión (q[9])
// y las XOR o XNOR encadenadas (q[8]). Latencia: 1 ciclo.
module tmds_dec (
  input  wire       clk,
  input  wire       rst,
  input  wire [9:0] q,
  output reg        de,
  output reg  [1:0] c,
  output reg  [7:0] d
);
  wire [7:0] m = q[9] ? ~q[7:0] : q[7:0];         // deshace la inversión
  wire [7:0] x = {m[7:1] ^ m[6:0], m[0]};         // XOR de bits vecinos
  always @(posedge clk) begin
    if (rst) begin
      {de, c, d} <= 0;
    end else begin
      case (q)
        10'b1101010100: {de, c} <= 3'b000;
        10'b0010101011: {de, c} <= 3'b001;
        10'b0101010100: {de, c} <= 3'b010;
        10'b1010101011: {de, c} <= 3'b011;
        default:        de <= 1'b1;
      endcase
      d <= q[8] ? x : {~x[7:1], x[0]};            // q[8] = 0: eran XNOR
    end
  end
endmodule
