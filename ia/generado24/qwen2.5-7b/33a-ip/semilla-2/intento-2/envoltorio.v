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
  
  // AXI4-Lite interface
  reg [31:0] ancho;
  always @(posedge aclk or negedge aresetn) begin
    if (!aresetn) ancho <= 640;
  end
  
  assign m_axis_y_tvalid = sobel_ip.val_s & m_axis_y_tready;
  assign s_axis_x_tlast = 1'b0; // Assuming no last signal from Sobel IP, we use a constant
  assign m_axis_y_tlast = sobel_ip.sof_s ? 1'b1 : (sobel_ip.val_s && !m_axis_y_tvalid) ? 1'b1 : 1'b0;
  
endmodule

