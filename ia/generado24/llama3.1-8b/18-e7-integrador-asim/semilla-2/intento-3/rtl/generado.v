module integrador_asim(
  input clk,
  input rst_sync,
  input signed [W-1:0] x,
  input x_val,
  input resta,
  output reg signed [A-1:0] y,
  output reg sat
);

reg [W-1:0] s;
wire x_new;

parameter W = 16, A = 20; // Definir los parámetros antes de usarlos

always @(posedge clk)
begin
  if (rst_sync)
    begin
      y <= 0;
      sat <= 0;
    end
  else if (x_val)
    begin
      if (resta)
        s = y - x;
      else
        s = y + x;
      // Saturación asimétrica
      case ({s[A-1], s})
        {(1'b0, {A{1'b0}})}: y <= s; // Saturación a -(2^(A-1))
        {(1'b1, {A{1'b0}})}: y <= (1 << (A-1)) - 1; // Saturación a 2^(A-1)-1
        default: y <= s;
      endcase
      sat <= ((s > (1 << (A-1)) - 1) || (s < -(1 << (A-1))));
    end
end

assign y = y;
assign sat = sat;

endmodule
