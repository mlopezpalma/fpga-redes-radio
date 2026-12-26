module captura_adc (
    input wire clk,
    input wire rst,
    input wire [3:0] ctrl,
    output reg adc_cs_n,
    output reg adc_sclk,
    output reg adc_sdo,
    output reg adc_sdo1,
    output wire m_axis_tvalid,
    output wire [15:0] m_axis_tdata,
    output wire m_axis_tlast,
    input wire s_axi_lite_arready,
    input wire s_axi_lite_awready,
    input wire s_axi_lite_wready,
    input wire s_axi_lite_bvalid,
    input wire s_axi_lite_arvalid,
    input wire s_axi_lite_awvalid,
    input wire s_axi_lite_wvalid,
    input wire [31:0] s_axi_lite_wdata,
    input wire [3:0] s_axi_lite_araddr,
    input wire [3:0] s_axi_lite_awaddr,
    output reg [31:0] s_axi_lite_rdata,
    output reg s_axi_lite_rvalid,
    output reg s_axi_lite_rresp
);

    // Internal signals
    reg [15:0] adc_data;
    reg [15:0] adc_data1;
    reg [23:0] cnt;
    reg [3:0] state;
    reg [7:0] shift_reg;
    reg [7:0] shift_reg1;
    reg [19:0] samples;
    reg [19:0] lost_samples;

    // ADC conversion
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            adc_data <= 16'b0;
            adc_data1 <= 16'b0;
            cnt <= 24'h0;
            state <= 4'b0000;
            shift_reg <= 8'b00000000;
            shift_reg1 <= 8'b00000000;
            samples <= 20'd0;
            lost_samples <= 20'd0;
        end else begin
            case (state)
                4'b0000: begin // Idle state
                    if (ctrl[3]) begin
                        shift_reg1 <= {shift_reg1, adc_data1[7:0]};
                        shift_reg <= {shift_reg, adc_data[7:0]};
                    end
                end
                4'b0001: begin // SCLK high
                    if (cnt < 24'd32) begin
                        cnt <= cnt + 1;
                    end else begin
                        cnt <= 24'h0;
                        state <= 4'b0010;
                    end
                end
                4'b0010: begin // SCLK low
                    if (cnt < 24'd32) begin
                        cnt <= cnt + 1;
                    end else begin
                        adc_sclk <= ~adc_sclk;
                        cnt <= 24'h0;
                        state <= 4'b0000;
                    end
                end
            endcase
        end
    end

    // ADC data capture
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            adc_cs_n <= 1;
        end else begin
            if (state == 4'b0000 && cnt == 24'd32) begin
                adc_data <= {adc_data[7:0], s_axi_lite_araddr[11:8]};
                adc_data1 <= {adc_data1[7:0], s_axi_lite_araddr[11:8]};
            end else if (state == 4'b0001 && cnt == 24'd32) begin
                adc_sdo <= shift_reg[7];
                adc_sdo1 <= shift_reg1[7];
                shift_reg <= {shift_reg, s_axi_lite_araddr[11:8]};
                shift_reg1 <= {shift_reg1, s_axi_lite_araddr[11:8]};
            end
        end
    end

    // AXI-Lite interface
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s_axi_lite_rvalid <= 0;
            s_axi_lite_rdata <= 32'b0;
            s_axi_lite_rresp <= 2'b00;
        end else begin
            if (s_axi_lite_arready && s_axi_lite_arvalid) begin
                case (s_axi_lite_araddr)
                    4'd1: begin
                        s_axi_lite_rdata[31:8] <= samples;
                        s_axi_lite_rdata[7:0] <= lost_samples;
                        s_axi_lite_rresp <= 2'b00;
                        s_axi_lite_rvalid <= 1;
                    end
                endcase
            end else begin
                s_axi_lite_rvalid <= 0;
            end
        end
    end

endmodule
