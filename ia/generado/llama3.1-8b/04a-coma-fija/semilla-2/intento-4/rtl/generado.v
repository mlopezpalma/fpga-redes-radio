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
      reg [FA+FB-FO-1:0] producto_int;
      case (modo)
        TRUNCAR:
          producto_int = a * b;
        ARRIBA:
          produto_int = $signed({a[WAO], {FA{1'b0}}}) + {{(b[WBO] & 1'b1), FA{1'b0}}} >> FA;
        CONVERGENTE:
          produto_int = $signed({a[WAO], b[WBO], {FA{1'b0}}}) + {{(b[WBO] & 1'b1), (a[WAO] & 1'b1), FA{1'b0}}} >> FA;
        LEJOS:
          produto_int = $signed({a[WAO-2], a[WAO-1], b[WBO-2], b[WBO-1], {FA{1'b0}}}) + {{(b[WBO] & 1'b1), (a[WAO] & 1'b1), (a[WAO-1] & 1'b1), FA{1'b0}}} >> FA;
      endcase
      reg [WO-1:0] ajustado_int;
      case (WO)
        16:
          ajustado_int = producto_int[WO-1:0];
        default:
          if (sat)
            ajustado_int = ((producto_int >= 0) ? (1 << (WO - 1)) - 1 : -(1 << (WO - 1)));
          else
            ajustado_int = (producto_int + (1 << WO)) >> WO;
      endcase
      y <= ajustado_int;
      desb <= (producto_int[WFO+1:WFO] != 0) | (sat && producto_int[WFO] != 0);
    end
end

endmodule
