module agc_log #(parameter W=12, GW=16, GF=8, SL=15, REF=512);
   input wire clk, rst;
   input wire signed [W-1:0] ent;
   output reg signed [W-1:0] sal;
   output reg [GW-1:0] gan;

   localparam LIM = (1 << (W - 1)) - 1;
   localparam AB = GW + SL;
   localparam ACC_MIN = 1 << SL;

   reg [AB-1:0] acc;
   reg signed [W-1:0] p, y;

   always @(posedge clk or posedge rst) begin
      if (rst) begin
         sal <= 0;
         gan <= 0;
         acc <= ACC_MIN;
         p <= 0;
         y <= 0;
      end else begin
         reg signed [W-1:0] g;
         reg signed [W-1:0] abs_y;

         g = acc >> SL;
         p = ent * g;
         abs_y = (y >= 0) ? y : -y;
         y = max_signed(LIM, min_signed(-LIM, p >> GF));
         acc = ACC_MIN + (g * (REF - abs_y));
         acc = max(ACC_MIN, min((1 << AB) - 1, acc));
      end
   end

   function signed max_signed;
      input signed a, b;
      if (a >= b)
         max_signed = a;
      else
         max_signed = b;
   endfunction

   function signed min_signed;
      input signed a, b;
      if (a <= b)
         min_signed = a;
      else
         min_signed = b;
   endfunction

   function signed abs;
      input signed x;
      if (x >= 0)
         abs = x;
      else
         abs = -x;
   endfunction
endmodule
