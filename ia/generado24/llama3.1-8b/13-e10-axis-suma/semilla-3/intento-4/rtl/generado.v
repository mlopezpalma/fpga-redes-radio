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

reg signed [31:0] acc;
reg signed [31:0] res;

always @(posedge clk) begin
  if (rst) begin
    acc <= 32'd0;
    res <= 32'd0;
  end else if (s_axis_tvalid && s_axis_tready) begin
    acc <= acc + s_axis_tdata;
    if (s_axis_tlast) begin
      case (acc[31])
        1'b0: res <= {acc[30:0], 1'b0};
        1'b1: res <= {32'd-2147483648, 1'b0};
      endcase
      acc <= 32'd0;
    end
  end
end

assign m_axis_tvalid = ~m_axis_tready || s_axis_tlast;
assign s_axis_tready = ~m_axis_tvalid & m_axis_tready;

assign m_axis_tdata = res;

endmodule
