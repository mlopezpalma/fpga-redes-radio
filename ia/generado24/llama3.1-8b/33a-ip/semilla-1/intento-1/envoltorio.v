// sobel_axi.v

module sobel_axi (
  input  wire       aclk,
  input  wire       aresetn,

  // AXI4-Lite
  output reg        s_axi_awaddr,
  output reg        s_axi_awvalid,
  input  wire       s_axi_awready,
  output reg        s_axi_wdata,
  output reg        s_axi_wstrb,
  output reg        s_axi_wlast,
  output reg        s_axi_wvalid,
  input  wire       s_axi_wready,
  input  wire       s_axi_bvalid,
  input  wire [31:0] s_axi_bresp,

  // AXI4-Stream (entrada)
  input  wire       s_axis_x_tvalid,
  input  wire [7:0] s_axis_x_tdata,
  input  wire       s_axis_x_tuser,
  output reg        s_axis_x_tready,

  // AXI4-Stream (salida)
  output reg        m_axis_y_tvalid,
  output reg [7:0]  m_axis_y_tdata,
  output reg        m_axis_y_tlast,
  output reg        m_axis_y_tuser,
  input  wire       m_axis_y_tready,

  // Estado y control
  output reg        CTRL.EN,
  output reg        CTRL.IRQ_EN,
  input  wire [31:0] CTRL.COUNT,
  input  wire [7:0]  CTRL.STATE
);

// Ventana de 3x3
wire [2:0] ventana [2:0][2:0];

assign ventana[0][0] = s_axis_x_tdata;
assign ventana[0][1] = s_axis_x_tdata[8];
assign ventana[0][2] = s_axis_x_tdata[16];
assign ventana[1][0] = s_axis_x_tdata[9];
assign ventana[1][1] = s_axis_x_tdata[17];
assign ventana[1][2] = s_axis_x_tdata[25];
assign ventana[2][0] = s_axis_x_tdata[10];
assign ventana[2][1] = s_axis_x_tdata[18];
assign ventana[2][2] = s_axis_x_tdata[26];

// Filtro de Sobel
wire [7:0] filtro [2:0][2:0];

for (genvar i = 0; i < 3; i++) begin
  for (genvar j = 0; j < 3; j++) begin
    assign filtro[i][j] = ventana[i][j] * sobel_coef[i][j];
  end
end

// Obtener los píxeles de salida
wire [7:0] pix_s [2:0][2:0];

for (genvar i = 0; i < 3; i++) begin
  for (genvar j = 0; j < 3; j++) begin
    assign pix_s[i][j] = filtro[i][j];
  end
end

// FIFO de salida
reg [7:0] fifo_out [15:0];

always @(posedge aclk) begin
  if (s_axis_x_tvalid && s_axis_x_tready) begin
    fifo_out[15:0] <= {pix_s[2][2], pix_s[1][2], pix_s[0][2],
                        pix_s[2][1], pix_s[1][1], pix_s[0][1],
                        pix_s[2][0], pix_s[1][0], pix_s[0][0]};
  end
end

// Control y estado
always @(posedge aclk) begin
  if (aresetn == 0) begin
    CTRL.EN <= 0;
    CTRL.IRQ_EN <= 0;
  end else begin
    CTRL.EN <= 1;
    CTRL.IRQ_EN <= 1;
  end
end

// Puertos de salida
always @(posedge aclk) begin
  if (m_axis_y_tready) begin
    m_axis_y_tvalid <= 1;
    m_axis_y_tdata <= fifo_out[15:0];
    m_axis_y_tlast <= 1;
  end else begin
    m_axis_y_tvalid <= 0;
    m_axis_y_tdata <= 8'b00000000;
    m_axis_y_tlast <= 0;
  end
end

// X_INTERFACE_INFO para Vivado
x_interface_info (
  .name("sobel_axi"),
  .description("Filtro de Sobel con AXI4-Lite y AXI4-Stream")
);

endmodule
