module agc_log (
  input clk,
  input rst,
  input [W-1:0] ent,
  output signed [W-1:0] sal,
  output reg [GW-1:0] gan
);

parameter W = 12;
parameter GW = 16;
parameter GF = 8;
parameter SL = 15;
parameter REF = 512;

reg [SL+GF-1:0] acc;
reg [W-1:0] p, y;

wire g = acc[SL+GF-1];

always @(posedge clk) begin
  if (rst) begin
    acc <= 'b0;
    p <= 'b0;
    y <= 'b0;
  end else begin
    y <= ent >= 0 ? ent : -ent;
    g <= acc[SL+GF-1] >> SL;
    p <= y * g;
    acc <= {p[GF-1], acc};
    if (g < REF) begin
      acc <= acc + $signed(g) * (REF - $signed(y));
    end else begin
      acc <= 'b0; // saturación
    end
  end
end

assign sal = y >= 0 ? y : -y;

always_comb begin
  case (acc[SL+GF-1])
    REF: gan <= 0;
    default: gan <= g >> SL;
  endcase
end

endmodule
