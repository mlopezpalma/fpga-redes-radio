// fir_axi.v

module fir_axi (
  // AXI4-Lite (control y estado)
  input  wire aclk,
  input  wire aresetn,
  output reg [31:0] s_axi_awaddr,
  output wire s_axi_awvalid,
  input  wire s_axi_awready,
  output reg [31:0] s_axi_wdata,
  output wire s_axi_wstrb,
  output wire s_axi_wvalid,
  input  wire s_axi_wready,
  output reg [31:0] s_axi_bresp,
  input  wire s_axi_bvalid,
  output wire s_axi_bready,

  // AXI4-Stream (datos)
  input  wire aclk_stream,
  input  wire s_axis_x_tvalid,
  input  wire [15:0] s_axis_x_tdata,
  output reg s_axis_x_tready,
  output wire m_axis_y_tvalid,
  output reg signed [15:0] m_axis_y_tdata,

  // Ocupación del FIFO de salida
  output reg [4:0] estado_ocupacion

);

// Módulo FIR
fir_ts u_fir (
  .clk(aclk),
  .rst(rst_nucleo),
  .x(s_axis_x_tdata[15:0]),
  .x_val(s_axis_x_tvalid),
  .y(m_axis_y_tdata),
  .y_val(y_val)
);

// Módulo FIFO
fifo #(.WIDTH(16), .DEPTH(16)) u_fifo (
  .clk(aclk_stream),
  .rst(rst_nucleo),
  .din(m_axis_y_tdata),
  .dout(fifo_dout),
  .full(fifo_full),
  .empty(fifo_empty)
);

// Módulo crédito
reg credito;
always @(posedge aclk_stream) begin
  if (s_axis_x_tvalid && !fifo_full) begin
    credito <= credito + 1'b1;
  end
end

// Atributos X_INTERFACE_INFO para Vivado
X_INTERFACE_INFO ("aclk", "s_axi_aclk", "AXI4-Lite clock")
X_INTERFACE_INFO ("aresetn", "s_axi_aresetn", "AXI4-Lite reset")

X_INTERFACE_INFO ("s_axis_x_tvalid", "s_axis_x_tvalid", "AXI4-Stream valid")
X_INTERFACE_INFO ("s_axis_x_tdata", "s_axis_x_tdata", "AXI4-Stream data")
X_INTERFACE_INFO ("m_axis_y_tvalid", "m_axis_y_tvalid", "AXI4-Stream valid")
X_INTERFACE_INFO ("m_axis_y_tdata", "m_axis_y_tdata", "AXI4-Stream data")

// Puertos del núcleo
reg [34:0] ctrl_en;
reg [17:0] fir_coef;

// Mapa de registros
reg [31:0] s_axi_awaddr_reg;
reg [31:0] s_axi_wdata_reg;
reg [4:0] estado_ocupacion_reg;

always @(posedge aclk) begin
  // Sincronización con el reloj del bus
  if (aresetn) begin
    ctrl_en <= 'b0;
    fir_coef <= 'b0;
  end else begin
    ctrl_en <= s_axi_awaddr_reg[34:31];
    fir_coef <= s_axi_wdata_reg[17:0];
  end

  // Uso de los registros
  if (s_axi_awvalid && s_axi_awready) begin
    s_axi_awaddr_reg <= s_axi_awaddr;
  end

  if (s_axi_wvalid && s_axi_wready) begin
    s_axi_wdata_reg <= s_axi_wdata;
  end

  // Ocupación del FIFO de salida
  estado_ocupacion_reg <= fifo_full ? 'b1 : 'b0;
end

// Puertos del núcleo
assign rst_nucleo = ~aresetn;

// Puertos AXI4-Stream
assign s_axis_x_tready = credito > 16'b1;

// Ocupación del FIFO de salida
assign estado_ocupacion = estado_ocupacion_reg;

endmodule

// fifo.v

module fifo (
  input wire clk,
  input wire rst,
  input wire [15:0] din,
  output reg [15:0] dout,
  output wire full,
  output wire empty
);

reg [15:0] datos [15:0];
integer i;

always @(posedge clk) begin
  if (rst) begin
    for (i = 0; i < 16; i++) begin
      datos[i] <= 'b0;
    end
  end else begin
    if (din != 'b0) begin
      datos[15] <= din;
      for (i = 14; i > 0; i--) begin
        datos[i] <= datos[i-1];
      end
    end

    if (datos[0] != 'b0) begin
      dout <= datos[0];
      datos[0] <= 'b0;
    end
  end
end

assign full = datos[15] != 'b0;

assign empty = datos[0] == 'b0;

endmodule
