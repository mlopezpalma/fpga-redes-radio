module fir_axi #(
  parameter N = 41,
  parameter WX = 16,
  parameter WC = 18,
  parameter FRAC = 17,
  parameter WA = 34,
  parameter WO = 16
) (
  input clk,
  input rst_n,
  input [WX-1:0] x,
  input x_val,
  output reg [WO-1:0] y,
  output logic y_val,
  input aclk,
  input aresetn,
  input [31:0] s_axi_awaddr,
  input s_axi_wvalid,
  input [31:0] s_axi_wdata,
  output reg s_axi_bready,
  input s_axi_arvalid,
  output reg [31:0] s_axi_rdata,
  output reg s_axi_rvalid,
  input s_axi_rready,
  output m_axis_y_tvalid,
  output reg [WO-1:0] m_axis_y_tdata,
  input m_axis_y_tready
);

  // AXI4-Lite Interface
  localparam ID = 26'h26A00100;
  localparam TOMAS = 41;
  localparam FIFO_WIDTH = 16;

  reg [3:0] state;
  assign s_axi_bready = 1'b1;
  always_ff @(posedge aclk or negedge aresetn) begin
    if (!aresetn)
      y_val <= 1'b0;
    else if (x_val && |state[4:0])
      y_val <= 1'b1;
  end

  // AXI4-Stream Interface
  axi_stream #(
    .TDATA_WIDTH(WO),
    .TUSER_WIDTH(0)
  ) u_axi_stream (
    .s_axis_aclk(aclk),
    .s_axis_tready(m_axis_y_tready),
    .m_axis_aclk(clk),
    .m_axis_tvalid(y_val),
    .m_axis_tdata(y)
  );

  // FIFO Interface
  fifo #(
    .DATA_WIDTH(WO),
    .DEPTH(FIFO_WIDTH)
  ) u_fifo (
    .clk(clk),
    .rst(!rst_n),
    .din(y),
    .wr_en(1'b1),
    .rd_en(m_axis_y_tready),
    .dout(s_axi_rdata[WO-1:0]),
    .empty()
  );

endmodule

module axi_stream #(
  parameter TDATA_WIDTH = 16,
  parameter TUSER_WIDTH = 0
) (
  input s_axis_aclk,
  output reg s_axis_tready,
  input m_axis_aclk,
  input [TDATA_WIDTH-1:0] m_axis_tdata,
  input m_axis_tvalid,
  output logic m_axis_tlast,
  output logic [TUSER_WIDTH-1:0] m_axis_tuser
);

  wire s_axis_tready;
  assign s_axis_tready = 1'b1;

  always_ff @(posedge m_axis_aclk) begin
    if (s_axis_tvalid) begin
      m_axis_tlast <= 1'b1;
    end else begin
      m_axis_tlast <= 1'b0;
    end
  end

endmodule

module fifo #(
  parameter DATA_WIDTH = 16,
  parameter DEPTH = 16
) (
  input clk,
  input rst,
  input [DATA_WIDTH-1:0] din,
  input wr_en,
  input rd_en,
  output reg [DATA_WIDTH-1:0] dout,
  output logic empty
);

  reg [DATA_WIDTH-1:0] data [DEPTH-1:0];
  reg [3:0] ptr;
  wire full = (ptr == DEPTH-2);
  assign empty = (ptr == '0);

  always_ff @(posedge clk or negedge rst) begin
    if (!rst) begin
      ptr <= '0;
    end else if (wr_en && !full) begin
      data[ptr] <= din;
      ptr <= ptr + 1;
    end else if (rd_en) begin
      dout <= data[ptr];
      ptr <= ptr - 1;
    end
  end

endmodule
