module sobel_axi (
  input wire aclk,
  input wire aresetn,
  input wire [7:0] s_axis_x_tdata,
  output reg       s_axis_x_tvalid,
  input wire s_axis_x_tready,
  output reg       s_axis_x_tlast,
  input wire [7:0] m_axis_y_tdata,
  output reg       m_axis_y_tvalid,
  input wire m_axis_y_tready,
  output reg       m_axis_y_tlast
);

  // Sobel IP module instantiation
  sobel_ts #(
    .ANCHO(640)
  ) sobel_ip (
    .clk(aclk),
    .rst(!aresetn),
    .val_e(s_axis_x_tvalid & s_axis_x_tready),
    .sof_e(1'b1),
    .pix_e(s_axis_x_tdata),
    .val_s(m_axis_y_tvalid),
    .sof_s(1'b0),
    .pix_s(m_axis_y_tdata)
  );

  // FIFO instantiation
  sobel_fifo #(.DEPTH(16)) fifo (
    .clk(aclk),
    .rst(!aresetn),
    .din(s_axis_x_tdata),
    .wr_en(s_axis_x_tvalid & s_axis_x_tready),
    .rd_en(m_axis_y_tvalid & m_axis_y_tready),
    .dout(fifo_dout),
    .empty(empty)
  );

  // AXI4-Lite interface
  reg [31:0] ancho;
  always @(posedge aclk or negedge aresetn) begin
    if (!aresetn) ancho <= 640;
  end

  assign m_axis_y_tvalid = !empty & fifo_dout_valid;
  assign s_axis_x_tlast = 1'b0; // Assuming no last signal from Sobel IP, we use a constant
  assign m_axis_y_tlast = (fifo_dout_valid && empty) ? 1'b1 : 1'b0;

endmodule

module sobel_ts #(
  parameter ANCHO = 640,
  parameter BPP   = 8
)(
  input wire clk,
  input wire rst,
  input wire val_e,
  input wire sof_e,
  input wire [BPP-1:0] pix_e,
  output reg         val_s,
  output reg         sof_s,
  output reg [BPP-1:0] pix_s
);

  // Sobel IP logic goes here (assuming it is already defined elsewhere)
  
endmodule

module sobel_fifo #(
  parameter DEPTH = 16
)(
  input wire clk,
  input wire rst,
  input wire [7:0] din,
  input wire wr_en,
  output reg [7:0] dout,
  input wire rd_en,
  output reg empty
);

  reg [7:0] data [DEPTH-1:0];
  reg [3:0] wr_ptr, rd_ptr;
  reg full;

  always @(posedge clk or negedge rst) begin
    if (!rst) begin
      wr_ptr <= 0;
      rd_ptr <= 0;
      empty <= 1'b1;
      full <= 1'b0;
    end else begin
      if (wr_en && !full) data[wr_ptr] <= din;
      if (rd_en) rd_ptr <= rd_ptr + 1;
      if (!wr_en && !rd_en) begin
        empty <= 1'b1;
        full <= 1'b0;
      end else if (wr_en && rd_en) begin
        if (wr_ptr == rd_ptr) empty <= 1'b1;
        wr_ptr <= wr_ptr + 1;
        full <= 1'b0;
      end else if (!wr_en && rd_en) begin
        if (rd_ptr >= DEPTH-1) empty <= 1'b1;
        rd_ptr <= rd_ptr + 1;
      end else if (wr_en && !rd_en) begin
        wr_ptr <= wr_ptr + 1;
        full <= 1'b0;
      end
    end
  end

  assign dout = data[rd_ptr];

endmodule
