module puente_wb_axil #(
    parameter AWSTRB_WIDTH = 4,
    parameter DATA_WIDTH  = 32
) (
    input wire clk,
    input wire rst,
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    input wire [5:0] wb_adr_i,
    input wire [AWSTRB_WIDTH-1:0] wb_sel_i,
    input wire [DATA_WIDTH-1:0] wb_dat_i,
    output wire [DATA_WIDTH-1:0] wb_dat_o,
    output wire wb_ack_o,
    output wire wb_err_o,
    input wire m_awvalid_i,
    output wire m_awready_o,
    input wire m_awaddr_i,
    output wire m_wvalid_o,
    output wire [AWSTRB_WIDTH-1:0] m_wstrb_o,
    input wire m_wdata_i,
    input wire m_bvalid_o,
    output wire m_bready_o,
    output wire [1:0] m_bresp_o,
    input wire m_arvalid_i,
    output wire m_arready_o,
    input wire m_araddr_i,
    output wire m_rvalid_o,
    output wire [DATA_WIDTH-1:0] m_rdata_o,
    output wire [1:0] m_rresp_o
);

reg wb_cyc_reg;
reg wb_stb_reg;
wire wb_we_reg = wb_we_i;

assign wb_cyc_reg = wb_cyc_i;
assign wb_stb_reg = wb_stb_i;

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_awvalid_o <= 0;
    else if (wb_cyc_reg && wb_stb_reg) begin
        wb_awvalid_o <= 1;
        m_awready_o   <= 1;
    end else if (!m_awvalid_i) begin
        wb_awvalid_o <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_arvalid_o <= 0;
    else if (wb_cyc_reg && wb_stb_reg) begin
        wb_arvalid_o <= 1;
        m_arready_o   <= 1;
    end else if (!m_arvalid_i) begin
        wb_arvalid_o <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        m_wvalid_o <= 0;
    else if (wb_cyc_reg && wb_stb_reg && wb_we_reg) begin
        m_wvalid_o <= 1;
        m_wstrb_o  <= wb_sel_i;
    end else if (!m_wvalid_i) begin
        m_wvalid_o <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_dat_o <= 0;
    else if (wb_cyc_reg && wb_stb_reg && !wb_we_reg && m_rvalid_i) begin
        wb_dat_o <= m_rdata_o;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_ack_o <= 0;
    else if (wb_cyc_reg && wb_stb_reg && !wb_we_reg && m_rvalid_i) begin
        wb_ack_o <= 1;
    end else if (!m_arvalid_i || !m_awvalid_i) begin
        wb_ack_o <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_err_o <= 0;
    else if (wb_cyc_reg && wb_stb_reg && m_rresp_o[1]) begin
        wb_err_o <= 1;
    end else begin
        wb_err_o <= 0;
    end
end

assign m_awaddr_o = wb_adr_i << 2;
assign m_araddr_o = wb_adr_i << 2;

endmodule

module pwm_wb #(
    parameter DATA_WIDTH = 32
) (
    input wire clk,
    input wire rst,
    output reg [DATA_WIDTH-1:0] pwm_o
);

reg [6:0] count;
parameter PERIOD = 7, CMP0 = 3;

always @(posedge clk or posedge rst) begin
    if (rst)
        count <= 0;
    else if (count == PERIOD - 1)
        count <= 0;
    else
        count <= count + 1;
end

assign pwm_o = (count < CMP0);

endmodule
