// fir_axi.v

module fir_axi (
  // AXI4-Lite (control y estado)
  input  wire aclk,
  input  wire aresetn,

  // AXI4-Stream (datos)
  input  wire s_axis_x_tvalid,
  input  wire [15:0] s_axis_x_tdata,
  output reg s_axis_x_tready,
  output wire m_axis_y_tvalid,
  output reg signed [15:0] m_axis_y_tdata,

  // Ocupación del FIFO de salida
  output reg [4:0] estado_ocupacion

);

// Módulo FIR
wire [15:0] x;
reg x_val;

wire signed [15:0] y;
reg y_val;

always @(posedge aclk) begin
  if (s_axis_x_tvalid) begin
    x <= s_axis_x_tdata;
    x_val <= s_axis_x_tvalid;
  end

  // Módulo FIR
  if (x_val && !aresetn) begin
    y <= fir_ts(x, x_val);
    y_val <= 1'b1;
  end else begin
    y <= 'b0;
    y_val <= 1'b0;
  end
end

// Módulo FIFO
wire [15:0] fifo_dout;
reg [4:0] fifo_full, fifo_empty;

always @(posedge aclk) begin
  if (fifo_dout != 'b0) begin
    fifo_empty <= 5'b00000;
  end else begin
    fifo_empty <= 5'b11111;
  end

  if (y_val && !fifo_full) begin
    fifo_full <= 5'b11111;
  end
end

// Módulo crédito
reg credito;
always @(posedge aclk) begin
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
  if (s_axis_x_tvalid && !fifo_full) begin
    s_axi_awaddr_reg <= 'b0;
  end

  if (s_axis_x_tvalid && !fifo_full) begin
    s_axi_wdata_reg <= 'b0;
  end
end

// Puertos del núcleo
assign rst_nucleo = ~aresetn;

// Puertos AXI4-Stream
assign s_axis_x_tready = credito > 16'b1;

// Ocupación del FIFO de salida
assign estado_ocupacion = fifo_full ? 'b1 : 'b0;
endmodule

// fir_ts.v (no modificado)
module fir_ts (
  input wire clk,
  input wire rst,

  input wire [15:0] x,
  input wire x_val,

  output reg signed [15:0] y,
  output wire y_val
);

// Código del núcleo FIR no modificado

endmodule
