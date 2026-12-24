// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 36a-8b10b: «Codificador y decodificador 8b/10b» con AXI4-Lite (s_axi) y AXI4-Stream.
// Los X_INTERFACE_* dejan que el empaquetador de Vivado infiera reloj, reset, interfaces e irq.
module c8b10b_axi (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi:s_axis_cod_ent:s_axis_dec_ent:m_axis_cod:m_axis_dec, ASSOCIATED_RESET aresetn" *)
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
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_cod_ent TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 0, TDATA_NUM_BYTES 1" *)
    input  wire [7:0]    s_axis_cod_ent_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_cod_ent TVALID" *)
    input  wire          s_axis_cod_ent_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_cod_ent TREADY" *)
    output wire          s_axis_cod_ent_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_cod_ent TUSER" *)
    input  wire          s_axis_cod_ent_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_dec_ent TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 0, TDATA_NUM_BYTES 2" *)
    input  wire [15:0]   s_axis_dec_ent_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_dec_ent TVALID" *)
    input  wire          s_axis_dec_ent_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 s_axis_dec_ent TREADY" *)
    output wire          s_axis_dec_ent_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_cod TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 0, TDATA_NUM_BYTES 2" *)
    output wire [15:0]   m_axis_cod_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_cod TVALID" *)
    output wire          m_axis_cod_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_cod TREADY" *)
    input  wire          m_axis_cod_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_cod TUSER" *)
    output wire          m_axis_cod_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_dec TDATA" *)
    (* X_INTERFACE_PARAMETER = "HAS_TLAST 0, TDATA_NUM_BYTES 2" *)
    output wire [15:0]   m_axis_dec_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_dec TVALID" *)
    output wire          m_axis_dec_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_dec TREADY" *)
    input  wire          m_axis_dec_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 m_axis_dec TUSER" *)
    output wire [1:0]    m_axis_dec_tuser,
    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire          irq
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
    c8b10b_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_cod_ent_valid(s_axis_cod_ent_tvalid), .s_cod_ent_ready(s_axis_cod_ent_tready),
        .s_cod_ent_data(s_axis_cod_ent_tdata), .s_cod_ent_user(s_axis_cod_ent_tuser),
        .s_dec_ent_valid(s_axis_dec_ent_tvalid), .s_dec_ent_ready(s_axis_dec_ent_tready),
        .s_dec_ent_data(s_axis_dec_ent_tdata), .m_cod_valid(m_axis_cod_tvalid),
        .m_cod_ready(m_axis_cod_tready), .m_cod_data(m_axis_cod_tdata),
        .m_cod_user(m_axis_cod_tuser), .m_dec_valid(m_axis_dec_tvalid),
        .m_dec_ready(m_axis_dec_tready), .m_dec_data(m_axis_dec_tdata),
        .m_dec_user(m_axis_dec_tuser), .irq(irq)
    );
endmodule
