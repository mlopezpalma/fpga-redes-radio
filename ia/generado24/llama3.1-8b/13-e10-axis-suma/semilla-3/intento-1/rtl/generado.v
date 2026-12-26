module axis_suma (
  input logic clk,
  input logic rst,

  // Entrada AXI4-Stream
  input wire signed [15:0] s_axis_tdata,
  input wire s_axis_tlast,
  input wire s_axis_tvalid,
  output wire s_axis_tready,

  // Salida AXI4-Stream
  output wire signed [31:0] m_axis_tdata,
  output wire m_axis_tvalid,
  input wire m_axis_tready
);

// Registros para sincronización y acumulación
reg signed [31:0] acc;
reg signed [31:0] res;

always_ff @(posedge clk) begin
  if (rst) begin
    acc <= 0;
    res <= 0;
  end else if (s_axis_tvalid && s_axis_tready) begin
    acc <= acc + s_axis_tdata;
    if (s_axis_tlast) begin
      res <= (acc & 0xFFFF_FFFF) - ((1 << 32) if (acc >> 31) else 0);
      acc <= 0;
    end
  end
end

// Salida AXI4-Stream
assign m_axis_tdata = res;
always_comb begin
  m_axis_tvalid = ~m_axis_tready || s_axis_tlast;
  s_axis_tready = ~m_axis_tvalid | m_axis_tready;
end

endmodule
