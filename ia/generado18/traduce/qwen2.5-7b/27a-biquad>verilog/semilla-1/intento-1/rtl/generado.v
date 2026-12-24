module biquad #(parameter W = 16, parameter C = 18)
   (input clk, rst, val_ent,
    input [W-1:0] x,
    input [C-1:0] b0, b1, b2, a1, a2,
    input modo, re, sat,
    output reg val_sal,
    output [W-1:0] y,
    output desb);
   localparam FC = C - 2;
   localparam WA = W + C + 3;
   localparam WS = WA + 1 - FC;

   reg [WA-1:0] ff;
   reg [FC+1:0] e1, e2;
   reg v1, v2;
   reg [W-1:0] x0, x1, x2, yr, y2;
   wire [WS-1:0] s;
   wire fuera;

   always @(posedge clk or posedge rst) begin
      if (rst) begin
         x0 <= 0; x1 <= 0; x2 <= 0;
         ff <= 0;
         e1 <= 0; e2 <= 0;
         v1 <= 0; v2 <= 0;
         yr <= 0; y2 <= 0;
         desb <= 0;
      end else if (val_ent) begin
         x0 <= x; x1 <= x0; x2 <= x1;
         v1 <= val_ent;
         ff <= b0 * x0 + b1 * x1 + b2 * x2;
         v2 <= v1;
      end

      acc <= ff - a1 * yr - a2 * y2;
      if (re) begin
         acc <= acc + {2{acc[WA-1:W]}} >> 1 - {FC+1{acc[W-1:0]}};
      end
      desv <= {{(WA+1){1'b0}}, 1'b0} - {(FC+1){1'b0}};
      if (modo) begin
         if (acc[WA-1]) begin
            desv <= {2{1'b1}} - 1;
         end else begin
            desv <= {{(FC+1){1'b0}}, 1'b1};
         end
      end

      suma <= {acc, 1'b0} + desv;
      s <= suma[WS-1:W];
      e <= {2{suma[W-1:0]}} - {FC+1{desv[W+1:0]}};

      if (rst) begin
         yr <= 0; y2 <= 0;
         e1 <= 0; e2 <= 0;
      end else if (v2) begin
         fuera = s[WS-1:W] != {{(WS-W){s[WS-1]}}, {W{1'b0}}};
         if (sat && fuera) begin
            yr <= {{1'b1, s[W-1:0]} ^ 16'd16384}; // máximo o mínimo
            desb <= 1;
         end else begin
            yr <= s[W-1:0];
            y2 <= yr;
            e1 <= e;
            e2 <= e1;
            desb <= fuera ? 1 : 0;
         end
      end

      val_sal <= rst ? 0 : v2;
   end
endmodule
