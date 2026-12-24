// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20b-conmutador-axis: «Conmutador AXI4-Stream de 4 a 2» con AXI4-Lite (s_axi) y AXI4-Stream.
// Los X_INTERFACE_* dejan que el empaquetador de Vivado infiera reloj, reset, interfaces e irq.
module conmutador_axi (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi:s_axis_x0:s_axis_x1:s_axis_x2:s_axis_x3:m_axis_y0:m_axis_y1, ASSOCIATED_RESET aresetn" *)
    input  wire          aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire          aresetn,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWADDR" *)
    (* X_INTERFACE_PARAMETER = "PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 4" *)
    input  wire [3:0]    s_axi_awaddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWVALID" *)
    input  wire          s_axi_awvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWREADY" *)
    output wire          s_axi_awready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WDATA" *)
    input  wire [31:0]   s_axi_wdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WSTRB" *)
    input  wire [3:0]    s_axi_wstrb,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WVALID" *)
    input  wire          s_axi_wvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WREADY" *)
    output wire          s_axi_wready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BRESP" *)
    output reg  [1:0]    s_axi_bresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BVALID" *)
    output reg           s_axi_bvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BREADY" *)
    input  wire          s_axi_bready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARADDR" *)
    input  wire [3:0]    s_axi_araddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARVALID" *)
    input  wire          s_axi_arvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARREADY" *)
    output wire          s_axi_arready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RDATA" *)
    output reg  [31:0]   s_axi_rdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RRESP" *)
    output reg  [1:0]    s_axi_rresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RVALID" *)
    output reg           s_axi_rvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RREADY" *)
    input  wire          s_axi_rready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x0 TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 1, TDATA_NUM_BYTES 2" *)
    input  wire [15:0]   s_axis_x0_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x0 TVALID" *)
    input  wire          s_axis_x0_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x0 TREADY" *)
    output wire          s_axis_x0_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x0 TLAST" *)
    input  wire          s_axis_x0_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x0 TUSER" *)
    input  wire          s_axis_x0_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x1 TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 1, TDATA_NUM_BYTES 2" *)
    input  wire [15:0]   s_axis_x1_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x1 TVALID" *)
    input  wire          s_axis_x1_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x1 TREADY" *)
    output wire          s_axis_x1_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x1 TLAST" *)
    input  wire          s_axis_x1_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x1 TUSER" *)
    input  wire          s_axis_x1_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x2 TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 1, TDATA_NUM_BYTES 2" *)
    input  wire [15:0]   s_axis_x2_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x2 TVALID" *)
    input  wire          s_axis_x2_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x2 TREADY" *)
    output wire          s_axis_x2_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x2 TLAST" *)
    input  wire          s_axis_x2_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x2 TUSER" *)
    input  wire          s_axis_x2_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x3 TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 1, TDATA_NUM_BYTES 2" *)
    input  wire [15:0]   s_axis_x3_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x3 TVALID" *)
    input  wire          s_axis_x3_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x3 TREADY" *)
    output wire          s_axis_x3_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x3 TLAST" *)
    input  wire          s_axis_x3_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_x3 TUSER" *)
    input  wire          s_axis_x3_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y0 TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 1, TDATA_NUM_BYTES 2" *)
    output wire [15:0]   m_axis_y0_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y0 TVALID" *)
    output wire          m_axis_y0_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y0 TREADY" *)
    input  wire          m_axis_y0_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y0 TLAST" *)
    output wire          m_axis_y0_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y0 TUSER" *)
    output wire [1:0]    m_axis_y0_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y1 TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 1, TDATA_NUM_BYTES 2" *)
    output wire [15:0]   m_axis_y1_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y1 TVALID" *)
    output wire          m_axis_y1_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y1 TREADY" *)
    input  wire          m_axis_y1_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y1 TLAST" *)
    output wire          m_axis_y1_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_y1 TUSER" *)
    output wire [1:0]    m_axis_y1_tuser
);
    wire clk_i = aclk;
    wire rst_i = ~aresetn;
    localparam OKAY = 2'b00, SLVERR = 2'b10;
    wire          wr_en, wr_err, rd_err;
    wire [1:0]    wr_idx, rd_idx;
    wire [31:0]   wr_data, rd_data;
    wire [3:0]    wr_strb;
    // ---- escritura: AW y W en cualquier orden; con los dos, un ciclo de wr_en y la respuesta
    reg aw_ok, w_ok;
    reg [1:0] aw_reg;
    reg [31:0] w_dato;
    reg [3:0] w_strb;
    assign s_axi_awready = ~aw_ok & ~s_axi_bvalid;
    assign s_axi_wready  = ~w_ok  & ~s_axi_bvalid;
    assign wr_en   = aw_ok & w_ok & ~s_axi_bvalid;
    assign wr_idx  = aw_reg;
    assign wr_data = w_dato;
    assign wr_strb = w_strb;
    always @(posedge aclk) begin
        if (rst_i) begin
            aw_ok <= 1'b0; w_ok <= 1'b0; s_axi_bvalid <= 1'b0; s_axi_bresp <= OKAY;
        end else begin
            if (s_axi_awvalid & s_axi_awready) begin
                aw_ok <= 1'b1; aw_reg <= s_axi_awaddr[3:2];
            end
            if (s_axi_wvalid & s_axi_wready) begin
                w_ok <= 1'b1; w_dato <= s_axi_wdata; w_strb <= s_axi_wstrb;
            end
            if (wr_en) begin
                aw_ok <= 1'b0; w_ok <= 1'b0;
                s_axi_bvalid <= 1'b1; s_axi_bresp <= wr_err ? SLVERR : OKAY;
            end else if (s_axi_bvalid & s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end
    // ---- lectura: AR se acepta si R está libre; el dato, registrado
    assign s_axi_arready = ~s_axi_rvalid;
    assign rd_idx = s_axi_araddr[3:2];
    always @(posedge aclk) begin
        if (rst_i) begin
            s_axi_rvalid <= 1'b0; s_axi_rdata <= 32'd0; s_axi_rresp <= OKAY;
        end else if (s_axi_arvalid & s_axi_arready) begin
            s_axi_rvalid <= 1'b1; s_axi_rdata <= rd_data; s_axi_rresp <= rd_err ? SLVERR : OKAY;
        end else if (s_axi_rready) begin
            s_axi_rvalid <= 1'b0;
        end
    end
    conmutador_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_x0_valid(s_axis_x0_tvalid), .s_x0_ready(s_axis_x0_tready), .s_x0_data(s_axis_x0_tdata),
        .s_x0_last(s_axis_x0_tlast), .s_x0_user(s_axis_x0_tuser), .s_x1_valid(s_axis_x1_tvalid),
        .s_x1_ready(s_axis_x1_tready), .s_x1_data(s_axis_x1_tdata), .s_x1_last(s_axis_x1_tlast),
        .s_x1_user(s_axis_x1_tuser), .s_x2_valid(s_axis_x2_tvalid), .s_x2_ready(s_axis_x2_tready),
        .s_x2_data(s_axis_x2_tdata), .s_x2_last(s_axis_x2_tlast), .s_x2_user(s_axis_x2_tuser),
        .s_x3_valid(s_axis_x3_tvalid), .s_x3_ready(s_axis_x3_tready), .s_x3_data(s_axis_x3_tdata),
        .s_x3_last(s_axis_x3_tlast), .s_x3_user(s_axis_x3_tuser), .m_y0_valid(m_axis_y0_tvalid),
        .m_y0_ready(m_axis_y0_tready), .m_y0_data(m_axis_y0_tdata), .m_y0_last(m_axis_y0_tlast),
        .m_y0_user(m_axis_y0_tuser), .m_y1_valid(m_axis_y1_tvalid), .m_y1_ready(m_axis_y1_tready),
        .m_y1_data(m_axis_y1_tdata), .m_y1_last(m_axis_y1_tlast), .m_y1_user(m_axis_y1_tuser)
    );
endmodule
