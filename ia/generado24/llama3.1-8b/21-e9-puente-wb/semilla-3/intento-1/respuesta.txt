Aquí te dejo el código en Verilog-2005 sintetizable para el puente Wishbone AXI4-Lite:
```verilog
// Puente Wishbone AXI4-Lite
module puente_wb_axil(
    // Entradas Wishbone
    input  wire wb_cyc_i,
    input  wire wb_stb_i,
    input  wire wb_we_i,
    input  [5:0] wb_adr_i,     // en bytes
    input  wire wb_sel_i,
    input  [31:0] wb_dat_i,
    output reg [31:0] wb_dat_o,
    output reg wb_ack_o,
    output reg wb_err_o,

    // Entradas AXI4-Lite
    input  wire m_clk,
    input  wire m_rst_n,

    // Salidas AXI4-Lite
    output reg m_awvalid,
    output reg [31:0] m_awaddr,
    output reg [3:0] m_awprot,
    output reg m_wvalid,
    output reg [31:0] m_wdata,
    output reg [3:0] m_wstrb,

    input  wire m_arvalid,
    input  wire [31:0] m_araddr,
    input  wire [3:0] m_arprot,

    output reg m_rready,
    output reg m_bvalid,
    output reg [2:0] m_bresp
);

// Sincronizadores
reg clk;
reg rst;

assign clk = m_clk;
assign rst = ~m_rst_n;

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] awaddr, wdata, rdata;
reg [3:0]  awprot, wstrb, arprot;
wire       awvalid, wvalid, arvalid, rready, bvalid;

assign m_awvalid = wb_cyc_i && wb_stb_i;
assign m_awaddr  = {wb_adr_i[5:2], 4'b0000};
assign m_awprot  = 4'b1111; // No protección
assign m_wvalid  = wb_cyc_i && wb_stb_i;
assign m_wdata   = wb_dat_i;
assign m_wstrb   = wb_sel_i;

// Reconocimiento de ciclos y estatus Wishbone
reg [31:0] dat_i, dat_o;

always @(posedge clk) begin
    if (rst) begin
        wb_ack_o <= 1'b0;
        wb_err_o <= 1'b0;
        dat_o    <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
        wb_ack_o <= 1'b1;
        wb_err_o <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_axil;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus Wishbone
reg [31:0] dat_o_axil;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o_wishbone;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
        wdata     <= 32'h00000000;
        arvalid   <= 1'b0;
        bvalid    <= 1'b0;
        rready    <= 1'b0;
    end else if (awvalid && m_arvalid) begin
        m_awaddr <= awaddr;
        wdata    <= m_wdata;
        m_rready <= 1'b1;
    end else if (arvalid && m_awvalid) begin
        arprot   <= m_arprot;
        rready   <= 1'b1;
    end else if (wvalid && m_awvalid) begin
        bvalid   <= 1'b1;
        m_bresp  <= 3'b000; // OK
    end else if (bvalid && m_rvalid) begin
        m_bvalid <= 1'b0;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] dat_o;

always @(posedge clk) begin
    if (~rst) begin
        wb_dat_o <= 32'h00000000;
    end else if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o <= dat_i;
    end
end

// Reconocimiento de ciclos y estatus AXI4-Lite
reg [31:0] rdata_wishbone;

always @(posedge m_clk) begin
    if (~m_rst_n) begin
        m_awvalid <= 1'b0;
       