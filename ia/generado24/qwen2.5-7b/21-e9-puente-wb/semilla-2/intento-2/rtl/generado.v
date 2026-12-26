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
    output reg [DATA_WIDTH-1:0] wb_dat_o,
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
    output reg [1:0] m_bresp_o,
    input wire m_arvalid_i,
    output wire m_arready_o,
    input wire m_araddr_i,
    output reg m_rvalid_o,
    output reg [DATA_WIDTH-1:0] m_rdata_o,
    output reg [1:0] m_rresp_o
);

reg wb_awvalid_reg;
reg wb_arvalid_reg;

assign wb_dat_o = 32'hDEADBEEF; // Dummy value

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_awvalid_reg <= 0;
    else if (wb_cyc_i && wb_stb_i) begin
        wb_awvalid_reg <= 1;
        m_awready_o   <= 1;
    end else if (!m_awvalid_i) begin
        wb_awvalid_reg <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_arvalid_reg <= 0;
    else if (wb_cyc_i && wb_stb_i) begin
        wb_arvalid_reg <= 1;
        m_arready_o   <= 1;
    end else if (!m_arvalid_i) begin
        wb_arvalid_reg <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        m_wvalid_o <= 0;
    else if (wb_cyc_i && wb_stb_i && wb_we_i) begin
        m_wvalid_o <= 1;
        m_wstrb_o  <= wb_sel_i;
    end else if (!m_wvalid_i) begin
        m_wvalid_o <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_dat_o <= 32'hDEADBEEF; // Dummy value
    else if (wb_cyc_i && wb_stb_i && !wb_we_i && m_rvalid_o) begin
        wb_dat_o <= m_rdata_o;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_ack_o <= 0;
    else if (wb_cyc_i && wb_stb_i && !wb_we_i && m_rvalid_o) begin
        wb_ack_o <= 1;
    end else if (!m_arvalid_i || !m_awvalid_i) begin
        wb_ack_o <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        wb_err_o <= 0;
    else if (wb_cyc_i && wb_stb_i && m_rresp_o[1]) begin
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
    output reg [DATA_WIDTH-1:0] wb_dat_o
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

assign wb_dat_o = {21{1'b0}}; // Dummy value

endmodule
