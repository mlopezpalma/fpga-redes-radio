// fir_axi.v

module fir_axi (
  input  wire          aclk,
  input  wire          aresetn,

  // AXI4-Lite
  output reg [31:0]    s_axi_awaddr,
  output reg           s_axi_awvalid,
  input  wire          s_axi_awready,
  output reg [31:0]    s_axi_wdata,
  output reg [3:0]     s_axi_wstrb,
  output reg           s_axi_wvalid,
  input  wire          s_axi_wready,
  input  wire [31:0]   s_axi_bresp,
  input  wire          s_axi_bvalid,

  // AXI4-Stream (entrada)
  input  wire          s_axis_x_tvalid,
  input  wire [15:0]   s_axis_x_tdata,
  output reg           s_axis_x_tready,

  // AXI4-Stream (salida)
  output reg [15:0]    m_axis_y_tdata,
  output reg           m_axis_y_tvalid,
  output reg           m_axis_y_tlast,
  input  wire          m_axis_y_tready
);

// FIFO de salida
reg [15:0] fifo_data [16:0];
reg [3:0] fifo_valid [16:0];

always @(posedge aclk) begin
  if (m_axis_y_tvalid && m_axis_y_tready) begin
    fifo_data[0] <= s_axis_x_tdata;
    fifo_valid[0] <= s_axis_x_tvalid;
    for (int i = 1; i < 16; i++) begin
      fifo_data[i] <= fifo_data[i-1];
      fifo_valid[i] <= fifo_valid[i-1];
    end
  end
end

// Credito M:N
reg credito;

always @(posedge aclk) begin
  if (s_axis_x_tvalid && s_axis_x_tready) begin
    credito <= ~fifo_valid[15];
  end
end

// Control de crédito
always @(posedge aclk) begin
  if (credito) begin
    s_axis_x_tready <= 1;
  end else begin
    s_axis_x_tready <= 0;
  end
end

// Nucleo FIR
wire clk, rst;

assign clk = aclk;
assign rst = ~aresetn;

fir_ts fir (
  .aclk(clk),
  .rst(rst),
  .x(s_axis_x_tdata),
  .x_val(s_axis_x_tvalid),
  .y(m_axis_y_tdata),
  .y_val(m_axis_y_tvalid)
);

// Registros AXI4-Lite
reg [31:0] ctrl_reg;
reg [17:0] estado_reg;

always @(posedge aclk) begin
  if (aresetn) begin
    ctrl_reg <= '0;
    estado_reg <= '0;
  end else if (s_axi_awvalid && s_axi_wvalid) begin
    ctrl_reg <= s_axi_wdata[31:24];
    estado_reg <= s_axi_wdata[23:8];
  end
end

// Interrupciones
reg irq;

always @(posedge aclk) begin
  if (estado_reg[4:0] == 16'hF) begin
    irq <= 1;
  end else begin
    irq <= 0;
  end
end

// Puerto de interrupción
assign irq_o = irq;

endmodule
