module captura_adc (
    input wire clk,
    input wire rst,
    input wire [3:0] ctrl,
    output reg adc_cs_n,
    output reg adc_sclk,
    output reg adc_sdo,
    output reg adc_sdo1,
    input wire m_axis_tvalid,
    output reg [15:0] m_axis_tdata,
    output reg m_axis_tlast,
    input wire s_axi_lite_arvalid,
    input wire [31:2] s_axi_lite_araddr,
    input wire s_axi_lite_rready,
    output reg s_axi_lite_rvalid,
    output reg [31:0] s_axi_lite_rdata,
    output reg s_axi_lite_rresp,
    input wire m_axis_tready
);

    parameter DIVISOR = 4;
    parameter PERIODO = 1000;
    parameter LONGITUD = 256;

    reg [7:0] estado;
    reg [31:0] muestras, perdidas;
    reg [31:0] periodo_sclk;
    reg [31:0] divisor;
    reg [31:0] ciclo;
    reg [31:0] muestra;
    reg [31:0] n_trama;
    reg [31:0] patron;
    reg [31:0] perdida_set;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            estado <= 8'b0000_0000;
            muestras <= 0;
            perdidas <= 0;
            ciclo <= 0;
            muestra <= 0;
            n_trama <= 0;
            patron <= 16'h0000;
            perdida_set <= 0;
        end else begin
            case (estado)
                8'b0000_0000: begin
                    if (m_axis_tvalid && m_axis_tready) begin
                        m_axis_tdata[15] <= 1; // Bit 15 a 1 para el canal 1
                        m_axis_tdata[14:0] <= muestra;
                        m_axis_tlast <= n_trama + 1 >= LONGITUD;
                        n_trama <= n_trama + 1;
                        muestras <= muestras + 1;
                    end
                end
                8'b0000_0001: begin
                    if (m_axis_tvalid && m_axis_tready) begin
                        m_axis_tdata[15] <= 0; // Bit 15 a 0 para el canal 0
                        m_axis_tdata[14:0] <= muestra;
                        m_axis_tlast <= n_trama + 1 >= LONGITUD;
                        n_trama <= n_trama + 1;
                        muestras <= muestras + 1;
                    end
                end
            endcase
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            periodo_sclk <= PERIODO;
            divisor <= DIVISOR;
            ciclo <= 0;
        end else begin
            if (ciclo == periodo_sclk - 1) begin
                if (m_axis_tvalid && m_axis_tready) begin
                    estado <= 8'b0000_0001;
                    muestra[15:0] <= ciclo[31:16];
                    n_trama <= 0;
                end else if (perdida_set) begin
                    perdidas <= perdidas + 1;
                    perdida_set <= 0;
                end
            end
            ciclo <= ciclo + 1;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            adc_cs_n <= 1;
            adc_sclk <= 1;
            adc_sdo <= 0;
            adc_sdo1 <= 0;
        end else begin
            case ({ctrl[3:0], ciclo})
                8'b0000_0000: begin
                    if (ciclo == periodo_sclk - 1) begin
                        adc_cs_n <= 1;
                        adc_sclk <= 1;
                    end else if (ciclo < periodo_sclk - 1 && ciclo % 2 == 0) begin
                        adc_sdo <= (muestra[31:16] >> (periodo_sclk - 1 - ciclo)) & 1;
                        adc_sdo1 <= (muestra[15:0] >> (periodo_sclk - 1 - ciclo)) & 1;
                    end else if (ciclo == periodo_sclk - 1) begin
                        adc_cs_n <= 0;
                        adc_sclk <= 0;
                    end
                end
            endcase
        end
    end

endmodule
