module captura_adc #(
    parameter PERIODO = 256,
    parameter LONGITUD = 8
) (
    input wire clk,
    input wire rst,
    input wire en,
    output reg adc_cs_n,
    output reg adc_sclk,
    input wire adc_sdo,
    input wire [31:0] s_axi_lite_araddr,
    input wire s_axi_lite_arvalid,
    output wire s_axi_lite_arready,
    output reg [31:0] s_axi_lite_rdata,
    output reg s_axi_lite_rresp,
    input wire s_axi_lite_rready,
    output wire m_axis_tvalid,
    output reg [15:0] m_axis_tdata,
    output reg m_axis_tlast,
    input wire m_axis_tready
);

    localparam FIFO_DEPTH = 8;
    reg [15:0] fifo_data [FIFO_DEPTH-1:0];
    reg [3:0] fifo_wptr, fifo_rptr;
    reg [2:0] ocupacion;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            adc_cs_n <= 1'b1;
            adc_sclk <= 1'b1;
            s_axi_lite_arready <= 1'b0;
            s_axi_lite_rdata <= 32'h0;
            s_axi_lite_rresp <= 2'b00;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast <= 1'b0;
            ocupacion <= 3'd0;
        end else begin
            if (en) begin
                case ({adc_cs_n, adc_sclk})
                    2'b00: begin
                        adc_sclk <= 1'b0;
                        adc_cs_n <= 1'b0;
                    end
                    2'b01: begin
                        adc_sclk <= 1'b1;
                        if (adc_sdo) begin
                            // New data available from ADC
                            if (fifo_rptr < FIFO_DEPTH-1) begin
                                fifo_data[fifo_rptr] <= {fifo_data[fifo_rptr][7:0], fifo_data[fifo_rptr+1][15:8]};
                                fifo_rptr <= fifo_rptr + 1;
                            end else begin
                                // FIFO full, mark as lost
                                m_axis_tlast <= 1'b0;
                                ocupacion <= 3'd8;
                            end
                        end else begin
                            // Invalid data from ADC
                            m_axis_tlast <= 1'b0;
                            ocupacion <= 3'd8;
                        end
                    end
                endcase
            end

            if (m_axis_tready) begin
                if (fifo_wptr < FIFO_DEPTH-1) begin
                    m_axis_tdata <= fifo_data[fifo_wptr];
                    m_axis_tlast <= (fifo_wptr == FIFO_DEPTH-2);
                    m_axis_tvalid <= 1'b1;
                    fifo_wptr <= fifo_wptr + 1;
                end else begin
                    // FIFO full, mark as lost
                    m_axis_tdata <= 16'h0;
                    m_axis_tlast <= 1'b0;
                    m_axis_tvalid <= 1'b0;
                end
            end else begin
                m_axis_tvalid <= 1'b0;
            end

            if (fifo_wptr == FIFO_DEPTH-2 && fifo_rptr < FIFO_DEPTH-1) begin
                // Update ocupacion
                if (fifo_data[fifo_rptr][7:0] != 16'h0) begin
                    ocupacion <= 3'd8 - (FIFO_DEPTH - 1 - fifo_rptr);
                end else begin
                    ocupacion <= 3'd8;
                end
            end

            if (~s_axi_lite_arvalid || ~s_axi_lite_rready) begin
                s_axi_lite_arready <= 1'b0;
            end else begin
                case (s_axi_lite_araddr[2:0])
                    3'b000: s_axi_lite_rdata <= {16'h0, ocupacion};
                    default: s_axi_lite_rdata <= 32'h0;
                endcase
                s_axi_lite_rresp <= 2'b00;
                s_axi_lite_arready <= 1'b1;
            end
        end
    end

endmodule
