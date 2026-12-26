module fir_axi(
  input  wire aclk,
  input  wire aresetn,

  // AXI4-Lite interface
  output reg [31:0] s_axi_awaddr,
  output reg [3:0]  s_axi_awprot,
  output reg        s_axi_awvalid,
  input  wire       s_axi_awready,
  output reg [31:0] s_axi_wdata,
  output reg [3:0]  s_axi_wstrb,
  output reg        s_axi_wvalid,
  input  wire       s_axi_wready,
  input  wire [1:0] s_axi_bresp,
  input  wire       s_axi_bvalid,
  output reg        s_axi_araddr,
  input  wire [3:0]  s_axi_arprot,
  output reg        s_axi_arvalid,
  input  wire       s_axi_arready,

  // AXI4-Stream interface
  output reg [15:0] m_axis_y_tdata,
  output reg        m_axis_y_tlast,
  output reg        m_axis_y_tvalid,
  input  wire       m_axis_y_tready,

  // FIFO de salida
  output reg [15:0] fifo_out_data,
  output reg [1:0]  fifo_out_valid,
  input  wire       fifo_out_ready,

  // Puertos del núcleo
  input  wire clk,
  input  wire rst,
  input  wire [15:0] x,
  input  wire        x_val,
  input  wire [15:0] y,
  input  wire        y_val
);

// Llamada al módulo del núcleo
fir_ts fir_instance(
  .clk(clk),
  .rst(rst),
  .x(x),
  .x_val(x_val),
  .y(y),
  .y_val(y_val)
);

// Mapeo de puertos AXI4-Lite
assign s_axi_awaddr = CTRL.ADR;
assign s_axi_awprot = CTRL.PROT;
assign s_axi_awvalid = CTRL.EN;
assign s_axi_wdata = CTRL.DAT;
assign s_axi_wstrb = CTRL.STB;
assign s_axi_wvalid = CTRL.EN;
assign s_axi_araddr = CTRL.ADR;
assign s_axi_arprot = CTRL.PROT;
assign s_axi_arvalid = CTRL.EN;

// Mapeo de puertos AXI4-Stream
assign m_axis_y_tdata = fir_instance.y;
assign m_axis_y_tlast = @cada 4;
assign m_axis_y_tvalid = fifo_out_valid;

// FIFO de salida
reg [15:0] fifo_data [16:0];
reg [1:0]  fifo_valid [16:0];

always @(posedge aclk) begin
  if (fifo_out_ready) begin
    for (int i = 0; i < 16; i++) begin
      if (fifo_valid[i]) begin
        fifo_data[fifo_valid[i]] <= fifo_data[fifo_valid[i] - 1];
        fifo_valid[fifo_valid[i]] <= fifo_valid[fifo_valid[i] - 1];
      end else begin
        fifo_data[15] <= fir_instance.y;
        fifo_valid[15] <= 1;
      end
    end
  end
end

// Credito para la contrapresión de m_axis_y
reg credito;

always @(posedge aclk) begin
  if (x_val && !credito) begin
    credito <= 1;
  end else if (!x_val && credito) begin
    credito <= 0;
  end
end

// Puente AXI4-Lite y AXI4-Stream
assign s_axis_x_tdata = x;
assign s_axis_x_tvalid = x_val;

always @(posedge aclk) begin
  if (m_axis_y_tready && credito) begin
    m_axis_y_tvalid <= 1;
  end else if (!m_axis_y_tready && !credito) begin
    m_axis_y_tvalid <= 0;
  end
end

assign fifo_out_data = fir_instance.y;
assign fifo_out_valid = credito;

endmodule
