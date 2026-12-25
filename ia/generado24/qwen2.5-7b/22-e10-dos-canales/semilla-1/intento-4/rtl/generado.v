module captura_adc(
    input wire clk,
    input wire rst_n,
    input wire [3:0] ctrl,
    output reg adc_cs_n,
    output reg adc_sclk,
    output reg adc_sdo,
    output reg adc_sdo1,
    input wire m_axis_tvalid,
    input wire [15:0] m_axis_tdata,
    input wire m_axis_tlast,
    output wire s_axi_lite_arready,
    output wire s_axi_lite_awready,
    output wire s_axi_lite_wready,
    output reg s_axi_lite_bresp,
    output reg s_axi_lite_rvalid,
    output reg [31:0] s_axi_lite_rdata
);

    // Internal signals
    reg [7:0] adc_data;
    reg [7:0] adc_data1;
    reg [255:0] samples;
    reg [255:0] samples1;
    reg [31:0] sample_count;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Initialize signals to their default values
            adc_cs_n <= 1'b1;
            adc_sclk <= 1'b1;
            adc_sdo <= 1'b0;
            adc_sdo1 <= 1'b0;
            s_axi_lite_arready <= 1'b0;
            s_axi_lite_awready <= 1'b0;
            s_axi_lite_wready <= 1'b0;
            s_axi_lite_bresp <= 2'b0;
            s_axi_lite_rvalid <= 1'b0;
            s_axi_lite_rdata <= 32'h0000_0000;
        end else begin
            // SPI control signals
            if (ctrl[3]) begin
                adc_sdo1 <= samples[sample_count[7:0]];
                sample_count <= sample_count + 1;
            end
            adc_sclk <= ~adc_sclk; // Toggle SCLK on each clock cycle

            // ADC CS_N control
            if (~adc_cs_n) begin
                adc_data <= {4{adc_sdo}};
                adc_data1 <= {4{adc_sdo1}};
                samples <= {samples, adc_data};
                samples1 <= {samples1, adc_data1};
                sample_count <= 0;
            end

            // AXI-Lite interface
            s_axi_lite_arready <= 1'b1; // Always ready for read address
            if (m_axis_tvalid) begin
                if (sample_count < 256) begin
                    s_axi_lite_rdata <= {s_axi_lite_rdata[30:0], m_axis_tdata};
                    s_axi_lite_rvalid <= 1'b1;
                    sample_count <= sample_count + 1;
                end else begin
                    s_axi_lite_rvalid <= 1'b0;
                end
            end else if (m_axis_tlast) begin
                s_axi_lite_bresp <= 2'b0; // Always OKAY response
                s_axi_lite_arready <= 1'b0; // Not ready for new read address after transfer
                s_axi_lite_awready <= 1'b0; // Not ready for write address
                s_axi_lite_wready <= 1'b0; // Not ready for data write
                s_axi_lite_rvalid <= 1'b0; // Data valid signal off
                sample_count <= 0;
            end
        end
    end

endmodule
