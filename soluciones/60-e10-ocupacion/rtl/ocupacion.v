// Solución 54.10: ocupación media de cada canal en grupos de 2^K barridos.
// Cuenta las máscaras de 60a (ocu_val, ocu_mask) y, al cerrar el grupo, saca los C
// contadores, uno por ciclo (sal_c = canal 1..C), mientras empieza el grupo siguiente.
module ocupacion #(
  parameter C = 15,                       // canales
  parameter K = 8                         // 2^K barridos por grupo
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          ocu_val,           // una máscara por barrido
  input  wire [C-1:0]  ocu_mask,
  output reg           sal_val,
  output reg  [3:0]    sal_c,
  output reg  [K:0]    sal_n              // de 0 a 2^K: K + 1 bits
);
  reg [K:0]   cnt [1:C];                  // contadores del grupo en curso
  reg [K:0]   cop [1:C];                  // copia del grupo cerrado
  reg [K-1:0] nb;                         // barridos del grupo
  reg [3:0]   vuelca;                     // canal que sale (0: nada)
  integer c;
  always @(posedge clk) begin
    sal_val <= 1'b0;
    if (rst) begin
      nb <= 0;  vuelca <= 0;
      for (c = 1; c <= C; c = c + 1) cnt[c] <= 0;
    end else begin
      if (ocu_val) begin
        nb <= nb + 1'b1;
        for (c = 1; c <= C; c = c + 1)
          if (nb == {K{1'b1}}) begin      // último barrido: copia y reinicia
            cop[c] <= cnt[c] + ocu_mask[c-1];
            cnt[c] <= 0;
          end else
            cnt[c] <= cnt[c] + ocu_mask[c-1];
        if (nb == {K{1'b1}}) vuelca <= 1;
      end
      if (vuelca != 0) begin
        sal_val <= 1'b1;
        sal_c   <= vuelca;
        sal_n   <= cop[vuelca];
        vuelca  <= (vuelca == C) ? 4'd0 : vuelca + 1'b1;
      end
    end
  end
endmodule
