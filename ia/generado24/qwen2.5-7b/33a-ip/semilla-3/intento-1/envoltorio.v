module sobel_axi (
    input wire aclk,
    input wire aresetn,
    input wire [7:0] s_axis_x_tdata,
    output reg s_axis_x_tvalid,
    input wire s_axis_x_tready,
    output reg s_axis_x_tlast,
    input wire s_axis_x_tuser,
    output wire m_axis_y_tvalid,
    input wire m_axis_y_tready,
    output reg [7:0] m_axis_y_tdata,
    output reg m_axis_y_tlast,
    output reg m_axis_y_tuser,
    input wire axi_aw_valid,
    output wire axi_aw_ready,
    input wire axi_w_valid,
    output wire axi_w_ready,
    input wire [31:0] axi_w_data,
    input wire axi_b_ready,
    output wire axi_b_valid,
    output wire [1:0] axi_b_response,
    input wire axi_ar_valid,
    output wire axi_ar_ready,
    output reg [31:0] axi_ar_address,
    output wire [3:0] axi_ar_len,
    output wire [2:0] axi_ar_size,
    output wire [1:0] axi_ar_burst,
    output wire [3:0] axi_ar_lock,
    output wire [3:0] axi_ar_cache,
    output wire [2:0] axi_ar_prot,
    output wire [3:0] axi_ar_qos,
    input wire axi_ar_valid,
    output wire axi_r_ready,
    input wire axi_r_valid,
    input wire [31:0] axi_r_data,
    input wire [1:0] axi_r_response,
    input wire [3:0] axi_r_last
);

    // Import the window function
    import ventana3x3::*;

    // Instantiate the Sobel core
    sobel sobel_core (
        .clk(aclk),
        .rst_n(!aresetn),
        .val_e(s_axis_x_tvalid & s_axis_x_tready),
        .sof_e(1'b0),
        .pix_e(s_axis_x_tdata),
        .val_s(m_axis_y_tvalid),
        .sof_s(1'b0),
        .pix_s(m_axis_y_tdata)
    );

    // FIFO for the output
    reg [3:0] fifo_count;
    wire full, empty;
    sobel_axi_fifo #(
        .DATA_WIDTH(8),
        .FIFO_DEPTH(16)
    ) i_fifo (
        .clk(aclk),
        .rst(!aresetn),
        .din(sobel_core.pix_s),
        .din_valid(sobel_core.val_s),
        .dout(m_axis_y_tdata),
        .dout_valid(m_axis_y_tvalid),
        .full(full),
        .empty(empty),
        .wr_en(s_axis_x_tvalid & s_axis_x_tready)
    );

    // Control signals
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            m_axis_y_tlast <= 1'b0;
            m_axis_y_tuser <= 1'b0;
            axi_aw_ready <= 1'b0;
            axi_w_ready <= 1'b0;
            axi_b_valid <= 1'b0;
            axi_ar_ready <= 1'b0;
            axi_r_ready <= 1'b0;
        end else begin
            m_axis_y_tlast <= sobel_core.val_s & empty;
            m_axis_y_tuser <= 1'b0;
            if (axi_aw_valid) begin
                axi_aw_ready <= 1'b1;
                axi_ar_address <= {{28{axi_aw_data[31]}}, axi_aw_data[7:0]};
                axi_ar_len <= 4'b0001;
                axi_ar_size <= 2'b00;
                axi_ar_burst <= 3'b010;
                axi_ar_lock <= 4'b0000;
                axi_ar_cache <= 4'b1111;
                axi_ar_prot <= 3'b000;
                axi_ar_qos <= 4'b0000;
            end else begin
                axi_aw_ready <= 1'b0;
            end
            if (axi_w_valid) begin
                axi_w_ready <= 1'b1;
            end else begin
                axi_w_ready <= 1'b0;
            end
            if (axi_b_valid) begin
                axi_b_response <= 2'b00;
            end
            if (axi_ar_valid) begin
                axi_ar_ready <= 1'b1;
            end else begin
                axi_ar_ready <= 1'b0;
            end
            if (axi_r_valid) begin
                axi_r_ready <= 1'b1;
                m_axis_y_tvalid <= 1'b1;
            end else begin
                m_axis_y_tvalid <= 1'b0;
            end
        end
    end

endmodule
