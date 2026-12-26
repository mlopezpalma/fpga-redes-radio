// Módulo sobel_axi
module sobel_axi (
  // Entradas
  input  wire         aclk,
  input  wire         aresetn,
  input  wire [31:0]  s_axis_x_tdata,
  input  wire        s_axis_x_tvalid,
  input  wire        s_axis_x_tready,
  input  wire [0:0]  s_axis_x_tuser,

  // Salidas
  output reg [31:0]  m_axis_y_tdata,
  output reg         m_axis_y_tvalid,
  output reg         m_axis_y_tlast,
  output reg [0:0]   m_axis_y_tuser,

  // AXI4-Lite
  output wire        s_axi_aclk,
  input  wire        s_axi_aresetn,
  output wire [31:0] s_axi_awaddr,
  output wire [2:0]  s_axi_awprot,
  output wire        s_axi_awvalid,
  input  wire        s_axi_awready,
  output wire [31:0] s_axi_wdata,
  output wire [3:0]  s_axi_wstrb,
  output wire        s_axi_wvalid,
  input  wire        s_axi_wready,
  input  wire [31:0] s_axi_bresp,
  output wire        s_axi_araddr,
  input  wire        s_axi_arvalid,
  output wire        s_axi_rdata,
  output wire [1:0]  s_axi_rresp,
  output wire        s_axi_rvalid,

  // Estado
  output reg [31:0]  ESTADO_FIFOSALIDA_OCCUPACION,
  output reg [31:0]  ESTADO_ESTADO
);

// Módulo ventana3x3
module ventana3x3 (
  input wire [7:0]   pix_e,
  output reg [15:0]  val_e,
  output reg        sof_e,

  input wire [7:0]   pix_s,
  output reg [15:0]  val_s,
  output reg        sof_s
);

// Instancia del módulo ventana3x3
ventana3x3 ventana3x3_inst (
  .pix_e(pix_e),
  .val_e(val_e),
  .sof_e(sof_e),

  .pix_s(pix_s),
  .val_s(val_s),
  .sof_s(sof_s)
);

// Instancia del módulo sobel
sobel sobel_inst (
  .clk(aclk),
  .rst(rst),

  .en(CTRL.EN),

  .x(s_axis_x_tdata[7:0]),
  .y(val_e),
  .z(val_s),

  .sof_e(sof_e),
  .sof_s(sof_s)
);

// Módulo FIFO
module fifo (
  input wire [31:0]  d,
  output reg [31:0]  q,

  input wire        wr_en,
  input wire        rd_en,

  input wire        full,
  input wire        empty,

  output wire        almost_full,
  output wire        almost_empty
);

// Instancia del módulo FIFO
fifo fifo_inst (
  .d(d),
  .q(q),

  .wr_en(wr_en),
  .rd_en(rd_en),

  .full(full),
  .empty(empty),

  .almost_full(almost_full),
  .almost_empty(almost_empty)
);

// Módulo AXI4-Lite
module axi_lite (
  input wire        aclk,
  input wire        aresetn,

  output wire [31:0] s_axi_awaddr,
  output wire [2:0]  s_axi_awprot,
  output wire        s_axi_awvalid,
  input  wire        s_axi_awready,
  output wire [31:0] s_axi_wdata,
  output wire [3:0]  s_axi_wstrb,
  output wire        s_axi_wvalid,
  input  wire        s_axi_wready,
  input  wire [31:0] s_axi_bresp,
  output wire        s_axi_araddr,
  input  wire        s_axi_arvalid,
  output wire        s_axi_rdata,
  output wire [1:0]  s_axi_rresp,
  output wire        s_axi_rvalid,

  // Estado
  output reg [31:0]  ESTADO_FIFOSALIDA_OCCUPACION,
  output reg [31:0]  ESTADO_ESTADO
);

// Instancia del módulo AXI4-Lite
axi_lite axi_lite_inst (
  .aclk(aclk),
  .aresetn(aresetn),

  .s_axi_awaddr(s_axi_awaddr),
  .s_axi_awprot(s_axi_awprot),
  .s_axi_awvalid(s_axi_awvalid),
  .s_axi_awready(s_axi_awready),
  .s_axi_wdata(s_axi_wdata),
  .s_axi_wstrb(s_axi_wstrb),
  .s_axi_wvalid(s_axi_wvalid),
  .s_axi_wready(s_axi_wready),
  .s_axi_bresp(s_axi_bresp),
  .s_axi_araddr(s_axi_araddr),
  .s_axi_arvalid(s_axi_arvalid),
  .s_axi_rdata(s_axi_rdata),
  .s_axi_rresp(s_axi_rresp),
  .s_axi_rvalid(s_axi_rvalid),

  // Estado
  .ESTADO_FIFOSALIDA_OCCUPACION(ESTADO_FIFOSALIDA_OCCUPACION),
  .ESTADO_ESTADO(ESTADO_ESTADO)
);

// Módulo AXI4-Stream
module axi_stream (
  input wire        aclk,
  input wire        aresetn,

  output wire [31:0] m_axis_y_tdata,
  output wire        m_axis_y_tvalid,
  output wire        m_axis_y_tlast,
  output wire [0:0]   m_axis_y_tuser
);

// Instancia del módulo AXI4-Stream
axi_stream axi_stream_inst (
  .aclk(aclk),
  .aresetn(aresetn),

  .m_axis_y_tdata(m_axis_y_tdata),
  .m_axis_y_tvalid(m_axis_y_tvalid),
  .m_axis_y_tlast(m_axis_y_tlast),
  .m_axis_y_tuser(m_axis_y_tuser)
);

// Conexiones
assign s_axi_awaddr = 'h00000004;
assign s_axi_awprot = 3'b000;
assign s_axi_awvalid = 1'b0;
assign s_axi_wdata = 'h00000000;
assign s_axi_wstrb = 4'b1111;
assign s_axi_wvalid = 1'b0;

// Estado
reg [31:0] ESTADO_FIFOSALIDA_OCCUPACION;
reg [31:0] ESTADO_ESTADO;

always @(posedge aclk) begin
  if (aresetn == 1'b0) begin
    ESTADO_FIFOSALIDA_OCCUPACION <= 'h00000000;
    ESTADO_ESTADO <= 'h00000000;
  end else begin
    // Actualizar estado según el flujo de datos
  end
end

// Módulo principal
module sobel_axi (
  input wire         aclk,
  input wire         aresetn,

  output reg [31:0]  m_axis_y_tdata,
  output reg         m_axis_y_tvalid,
  output reg         m_axis_y_tlast,
  output reg [0:0]   m_axis_y_tuser
);

// Instancia del módulo sobel_axi
sobel_axi sobel_axi_inst (
  .aclk(aclk),
  .aresetn(aresetn),

  .m_axis_y_tdata(m_axis_y_tdata),
  .m_axis_y_tvalid(m_axis_y_tvalid),
  .m_axis_y_tlast(m_axis_y_tlast),
  .m_axis_y_tuser(m_axis_y_tuser)
);

endmodule
