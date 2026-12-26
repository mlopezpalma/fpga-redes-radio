module puente_wb_axil #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 32
) (
    input wire clk,
    input wire rst,
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    input wire [ADDR_WIDTH-1:0] wb_adr_i,
    input wire [DATA_WIDTH-1:0] wb_sel_i,
    input wire [DATA_WIDTH-1:0] wb_dat_i,
    output reg [DATA_WIDTH-1:0] wb_dat_o,
    output reg wb_ack_o,
    output reg wb_err_o,
    input wire m_aw_valid,
    input wire [ADDR_WIDTH+2:0] m_aw_addr,
    input wire [2:0] m_aw_len,
    input wire m_w_valid,
    input wire [DATA_WIDTH-1:0] m_w_data,
    input wire [3:0] m_w_strb,
    output reg m_b_ready,
    input wire m_ar_valid,
    input wire [ADDR_WIDTH+2:0] m_ar_addr,
    input wire [2:0] m_ar_len,
    output reg m_r_valid,
    output reg [DATA_WIDTH-1:0] m_r_data,
    output reg m_r.resp
);
    reg m_aw_ready;
    reg m_w_ready;
    reg m_b_valid;
    reg m_ar_ready;
    reg m_r_valid_int;

    always @(posedge clk) begin
        if (rst) begin
            wb_dat_o <= 0;
            wb_ack_o <= 0;
            wb_err_o <= 0;
            m_b_ready <= 0;
            m_r_valid <= 0;
            m_r_data <= 0;
            m_r.resp <= 0;
        end else begin
            if (wb_stb_i & wb_cyc_i) begin
                wb_dat_o <= wb_dat_i;
                if (wb_we_i) begin
                    m_aw_ready <= 1;
                    m_w_ready <= 1;
                    m_ar_ready <= 0;
                end else begin
                    m_aw_ready <= 0;
                    m_w_ready <= 0;
                    m_ar_ready <= 1;
                end
            end else if (m_ar_valid & m_ar.ready) begin
                wb_dat_o <= m_r_data;
                wb_ack_o <= 1;
                wb_err_o <= (m_r.resp == 'bSLVERR);
                m_r_valid <= 1;
            end else if (m_w_valid & m_w_ready) begin
                wb_ack_o <= 1;
                wb_err_o <= 0;
                m_b_valid <= 1;
            end else begin
                wb_dat_o <= 0;
                wb_ack_o <= 0;
                wb_err_o <= 0;
                m_b_valid <= 0;
                m_r.valid <= 0;
            end
        end
    end

    assign m_aw_ready = (wb_stb_i & wb_cyc_i) & ~wb_we_i;
    assign m_w_ready = (wb_stb_i & wb_cyc_i) & wb_we_i;
    assign m_b_valid = (m_aw_valid & m_aw.ready) & m_b_ready;
    assign m_ar_ready = (wb_stb_i & wb_cyc_i) & wb_we_i;

endmodule

module pwm_wb #(
    parameter ADDR_WIDTH = 6
) (
    input wire clk,
    input wire rst,
    output reg [21:0] pwm_o,
    input wire [ADDR_WIDTH-1:0] adr,
    input wire [31:0] dat_i,
    output reg [31:0] dat_o
);
    reg [21:0] val;

    always @(posedge clk) begin
        if (rst) begin
            pwm_o <= 0;
            val <= 0;
        end else begin
            case (adr)
                4'h0: pwm_o <= val[21];
                default: ;
            endcase
        end
    end

    always @(posedge clk) begin
        if (rst) val <= 0;
        else if (adr == 4'hC && dat_i != 0) val <= {val[19:0], dat_i[31:28]};
    end
endmodule
