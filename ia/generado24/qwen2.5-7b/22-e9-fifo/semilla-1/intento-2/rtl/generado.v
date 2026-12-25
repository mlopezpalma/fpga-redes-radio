module captura_adc (
    input wire clk,
    input wire rst,
    // AXI-Lite interface
    input wire [31:0] s_axi_lite_awaddr,
    input wire [31:0] s_axi_lite_wdata,
    input wire [3:0] s_axi_lite_wstrb,
    input wire s_axi_lite_wvalid,
    output wire s_axi_lite_wready,
    input wire s_axi_lite_bresp,
    input wire [31:0] s_axi_lite_araddr,
    output wire [31:0] s_axi_lite_rdata,
    output wire [1:0] s_axi_lite_rresp,
    input wire s_axi_lite_rvalid,
    output wire s_axi_lite_rready,
    // ADC interface
    input wire adc_sdo,
    input wire adc_cs_n,
    input wire adc_sclk,
    // AXI-Stream interface
    output wire m_axis_tvalid,
    output wire [15:0] m_axis_tdata,
    output wire m_axis_tlast,
    input wire m_axis_tready,
    // Interrupts
    output wire irq
);

    parameter PERIODO = 10;
    parameter LONGITUD = 8;

    reg [31:0] divisor, periodo, longitud, muestras, perdidas;
    reg [15:0] estado;
    reg [7:0] ocupacion;
    reg en, patron, irq_en;
    reg [24:0] cuenta_patron;
    reg [15:0] sr;
    reg [15:0] tvalid_reg, tdata_reg, tlast_reg;
    reg [15:0] fifo [7:0];
    integer i;

    // FIFO
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ocupacion <= 8'h00;
        end else begin
            for (i = 0; i < LONGITUD; i = i + 1) begin
                if (fifo[i] != 0 && m_axis_tready == 1'b1) begin
                    fifo[i] <= 0;
                end
            end
            ocupacion <= $unsigned({fifo[7], fifo[6], fifo[5], fifo[4], fifo[3], fifo[2], fifo[1], fifo[0]});
        end
    end

    // AXI-Lite interface
    assign s_axi_lite_wready = 1;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            divisor <= 4'd4;
            periodo <= 32'd1000;
            longitud <= 16'd256;
            muestras <= 32'd0;
            perdidas <= 32'd0;
            en <= 1'b0;
            patron <= 1'b0;
            irq_en <= 1'b0;
        end else begin
            case (s_axi_lite_awaddr)
                8'h0: divisor <= s_axi_lite_wdata[7:0];
                8'h2: periodo <= s_axi_lite_wdata;
                8'h4: longitud <= s_axi_lite_wdata[15:0];
                8'h6: muestras <= s_axi_lite_wdata;
                8'h7: perdidas <= s_axi_lite_wdata;
            endcase
        end
    end

    // AXI-Stream interface
    assign m_axis_tvalid = (ocupacion != 8'h00) & m_axis_tready;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tvalid_reg <= 16'd0;
            tdata_reg <= 16'd0;
            tlast_reg <= 1'b0;
        end else begin
            if (m_axis_tvalid == 1 && m_axis_tready == 1) begin
                for (i = 0; i < LONGITUD; i = i + 1) begin
                    if (fifo[i] != 0) begin
                        tdata_reg <= fifo[i][15:0];
                        tlast_reg <= fifo[i][16];
                        fifo[i] <= 0;
                        break;
                    end
                end
            end else if (m_axis_tvalid == 1 && m_axis_tready == 1) begin
                // Ensure only one transfer per cycle
                tdata_reg <= 16'd0;
                tlast_reg <= 1'b0;
            end
        end
    end

    // ADC interface
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            en <= 1'b0;
            patron <= 1'b0;
            sr <= 16'd0;
            cuenta_patron <= 16'd0;
            irq_en <= 1'b0;
        end else begin
            // SPI logic
            // ...
        end
    end

    // Interrupts
    assign irq = (perdidas != 0) ? 1 : 0;

endmodule
