module fir_axi #(
  parameter N = 41,
  parameter WX = 16,
  parameter WC = 18,
  parameter FRAC = 17,
  parameter WA = 34,
  parameter WO = 16
) (
  input logic clk,
  input logic rst_n,
  input logic [WX-1:0] x,
  input logic x_val,
  output logic [WO-1:0] y,
  output logic y_val,
  input logic aclk,
  input logic aresetn,
  input logic [31:0] s_axi_awaddr,
  input logic s_axi_wvalid,
  input logic [31:0] s_axi_wdata,
  output logic s_axi_bready,
  input logic s_axi_arvalid,
  output logic [31:0] s_axi_rdata,
  output logic s_axi_rvalid,
  input logic s_axi_rready,
  output logic [WO-1:0] m_axis_y_tdata,
  output logic m_axis_y_tvalid,
  input logic m_axis_y_tready
);

  // AXI4-Lite Interface
  localparam ID = 26'h26A00100;
  localparam TOMAS = 41;
  localparam FIFO_WIDTH = 16;

  wire [3:0] state;
  assign s_axi_bready = 1'b1;
  assign m_axis_y_tvalid = y_val;
  assign y_val = |state[4:0];

  // AXI4-Stream Interface
  axi_stream #(
    .TDATA_WIDTH(WO),
    .TUSER_WIDTH(0)
  ) axi_stream (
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
    .dout(s_axi_rdata),
    .empty()
  );

  // AXI4-Lite Interface
  axi_lite #(
    .ID(ID),
    .ADDR_WIDTH(4)
  ) u_axi (
    .aclk(aclk),
    .aresetn(aresetn),
    .s_axi_awaddr(s_axi_awaddr),
    .s_axi_wvalid(s_axi_wvalid),
    .s_axi_wdata(s_axi_wdata),
    .s_axi_bready(1'b1),
    .s_axi_arvalid(s_axi_arvalid),
    .s_axi_rready(s_axi_rready),
    .m_axi_awaddr(),
    .m_axi_wdata(),
    .m_axi_wstrb(),
    .m_axi_wlast(),
    .m_axi_bresp(),
    .m_axi_araddr(),
    .m_axi_rdata(),
    .m_axi_rresp()
  );

endmodule

module axi_stream #(
  parameter TDATA_WIDTH = 16,
  parameter TUSER_WIDTH = 0
) (
  input logic s_axis_aclk,
  output logic s_axis_tready,
  input logic m_axis_aclk,
  input logic [TDATA_WIDTH-1:0] m_axis_tdata,
  input logic m_axis_tvalid,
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
  input logic clk,
  input logic rst,
  input logic [DATA_WIDTH-1:0] din,
  input logic wr_en,
  input logic rd_en,
  output logic [DATA_WIDTH-1:0] dout,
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
