module captura_adc(
    input clk,
    input rst,
    input [31:0] s_axi_lite_addr,
    input [31:0] s_axi_lite_wdata,
    input [3:0] s_axi_lite_wstrb,
    input s_axi_lite_wvalid,
    output reg s_axi_lite_wready,
    input s_axi_lite_rvalid,
    output reg s_axi_lite_rready,
    output [31:0] s_axi_lite_rdata,
    output [1:0] s_axi_lite_rresp,

    input M_ACLK,
    input MARESETn,
    input [3:0] MADDR,
    input MVALID,
    output reg MWAITREQn,
    input [31:0] MWDATA,
    output reg MWIDEBUSY,

    input ADC_CS_N,
    input ADC_SCLK,
    input ADC_SDO,
    output reg ADC_SDO1,

    output irq,

    output [15:0] M_TDATA,
    output [1:0] M_TVALID,
    output TLAST,
    input M_TREADY
);

reg [31:0] regs;
reg [3:0] ctrl;

wire [7:0] muestras, perdidas;
wire [2:0] estado;
wire [15:0] data1, data2;
wire [12:0] sdo, sdo1;

AdcSerie adc_serie(.CS_N(ADC_CS_N), .SCLK(ADC_SCLK));
reg [12:0] adc_data;

always @(posedge clk) begin
    if (rst) begin
        regs <= 'h000;
        ctrl <= 4'b0;
        muestras <= 8'd0;
        perdidas <= 16'd0;
        estado <= 3'd0;
        data1 <= 16'd0;
        data2 <= 16'd0;
    end else begin
        if (s_axi_lite_wvalid) begin
            case (MADDR)
                4'h000: begin
                    regs[31:24] = s_axi_lite_wdata[31:24];
                    ctrl = s_axi_lite_wstrb & s_axi_lite_wdata[3:0];
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (MVALID) begin
            MWAITREQn <= 1'b0;
            MWIDEBUSY <= 1'b0;
            case (MADDR)
                4'h000: begin
                    MWDATA = {regs[31:24], ctrl};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (s_axi_lite_rvalid) begin
            s_axi_lite_rready <= 1'b1;
            case (MADDR)
                4'h000: begin
                    s_axi_lite_rdata = {regs[31:24], ctrl};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (ADC_CS_N == 1'b0) begin
            adc_data <= adc_serie.paso(ADC_SCLK);
        end else begin
            adc_data <= 'h000;
        end

        if (ctrl[3] == 1'b1) begin
            data2 = {data2, adc_data};
            ADC_SDO1 <= data2[12];
        end else begin
            data1 = {data1, adc_data};
            ADC_SDO1 <= data1[15];
        end

        if (ctrl[3] == 1'b0) begin
            muestras <= muestras + 1;
        end else begin
            muestras <= (muestras + 2) & 8'd7FF;
            perdidas <= (perdidas + 1) & 16'dFFFF;
        end

        if (estado == 3'b000) begin
            estado <= 3'b001;
        end else if (estado == 3'b001) begin
            if ((ADC_SCLK == 1'b0 && ADC_CS_N == 1'b0)) begin
                estado <= 3'b010;
                data2 = {data2, 'h000};
            end else if (ADC_CS_N == 1'b0 && ADC_SCLK == 1'b1) begin
                estado <= 3'b011;
                data2 = {data2, adc_data};
            end
        end else if (estado == 3'b010) begin
            if ((ADC_SCLK == 1'b0 && ADC_CS_N == 1'b0)) begin
                estado <= 3'b000;
            end else if (ADC_CS_N == 1'b0 && ADC_SCLK == 1'b1) begin
                estado <= 3'b011;
                data2 = {data2, adc_data};
            end
        end else if (estado == 3'b011) begin
            if ((ADC_SCLK == 1'b0 && ADC_CS_N == 1'b0)) begin
                estado <= 3'b000;
            end else if (ADC_CS_N == 1'b0 && ADC_SCLK == 1'b1) begin
                data2 = {data2, adc_data};
            end
        end

        if (MVALID) begin
            MWAITREQn <= 1'b0;
            MWIDEBUSY <= 1'b0;
            case (MADDR)
                4'h000: begin
                    MWDATA = {ADC_SDO1, ADC_SDO};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (s_axi_lite_rvalid) begin
            s_axi_lite_rready <= 1'b1;
            case (MADDR)
                4'h000: begin
                    s_axi_lite_rdata = {ADC_SDO1, ADC_SDO};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (irq_en && estado == 3'b011) begin
            irq <= 1'b1;
        end else begin
            irq <= 1'b0;
        end

        if (MVALID) begin
            MWAITREQn <= 1'b0;
            MWIDEBUSY <= 1'b0;
            case (MADDR)
                4'h000: begin
                    MWDATA = {TLAST, M_TVALID, muestras};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (s_axi_lite_rvalid) begin
            s_axi_lite_rready <= 1'b1;
            case (MADDR)
                4'h000: begin
                    s_axi_lite_rdata = {TLAST, M_TVALID, muestras};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (s_axi_lite_wvalid) begin
            case (MADDR)
                4'h000: begin
                    MWAITREQn <= 1'b0;
                    MWIDEBUSY <= 1'b0;
                    MWDATA = {TLAST, M_TVALID, muestras};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (MVALID) begin
            MWAITREQn <= 1'b0;
            MWIDEBUSY <= 1'b0;
            case (MADDR)
                4'h000: begin
                    MWDATA = {TLAST, M_TVALID, muestras};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

        if (s_axi_lite_rvalid) begin
            s_axi_lite_rready <= 1'b1;
            case (MADDR)
                4'h000: begin
                    s_axi_lite_rdata = {TLAST, M_TVALID, muestras};
                end
                default: begin
                    $error("Direccion no soportada");
                end
            endcase
        end

    end else begin
        MWAITREQn <= 1'b0;
        MWIDEBUSY <= 1'b0;
        s_axi_lite_rready <= 1'b0;
    end

endmodule
