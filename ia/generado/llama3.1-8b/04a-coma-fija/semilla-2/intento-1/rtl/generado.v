module coma_fija (
  input  wire clk,
  input  wire rst,
  input  wire [WA-1:0] a,
  input  wire [WB-1:0] b,
  input  wire [2:0] modo,
  input  wire sat,
  output reg val_ent,
  output reg val_sal,
  output reg desb,
  output reg [WO-1:0] y
);

reg [FA+FB-FO-1:0] producto;
reg [WO-1:0] ajustado;

always @(posedge clk)
begin
  if (rst)
    begin
      val_ent <= 0;
      val_sal <= 0;
    end
  else
    begin
      val_ent <= 1;
      #LATENCIA
      val_sal <= 1;
      case (modo)
        TRUNCAR:
          producto <= a * b;
        ARRIBA:
          producto <= redondea(a * b, FA + FB - FO, modo);
        CONVERGENTE:
          producto <= redondea(redondea(a * b, FA + FB - FO, modo), 1, modo);
        LEJOS:
          producto <= redondea(redondea(redondea(a * b, FA + FB - FO, modo), 1, modo), FA + FB - FO - 1, modo);
      endcase
      ajustado <= ajusta(producto[WO-1:0], WO, sat);
      y <= ajustado;
      desb <= (producto[WFO+1:WFO] != 0) | (sat && producto[WFO] != 0);
    end
end

function [FA+FB-FO-1:0] redondea (
  input [WA+WB-1:0] p,
  input [2:0] k,
  input [2:0] modo
);
  case (modo)
    TRUNCAR:
      redondea <= p[WA+WB-k-1:WA+WB-k-FA-FB];
    ARRIBA:
      redondea <= $signed({p[k-1], {k{1'b0}}}) + {{(p[WAO+WBO-k-1] & 1'b1), k-1{1'b0}}} >> k;
    CONVERGENTE:
      redondea <= $signed({p[k-2], p[k-1], {k{1'b0}}}) + {{(p[WAO+WBO-k-1] & 1'b1), (p[WAO+WBO-k-2] & 1'b1), k-2{1'b0}}} >> k;
    LEJOS:
      redondea <= $signed({p[k-3], p[k-2], p[k-1], {k{1'b0}}}) + {{(p[WAO+WBO-k-1] & 1'b1), (p[WAO+WBO-k-2] & 1'b1), (p[WAO+WBO-k-3] & 1'b1), k-3{1'b0}}} >> k;
  endcase
endfunction

function [WO-1:0] ajusta (
  input [WO-1:0] s,
  input [2:0] wo,
  input sat
);
  case (wo)
    16:
      ajusta <= s;
    default:
      if (sat)
        ajusta <= ((s >= 0) ? (1 << (wo - 1)) - 1 : -(1 << (wo - 1)));
      else
        ajusta <= (s + (1 << wo)) >> wo;
  endcase
endfunction

endmodule
