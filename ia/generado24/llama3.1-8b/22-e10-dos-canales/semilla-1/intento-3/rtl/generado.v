// Definición de las interfaces
interface axis_if;
    logic tvalid;
    logic [15:0] tdata;
    logic tlast;

    modport m_axis (
        output tvalid,
        output tdata,
        output tlast
    );
endinterface

interface axi_lite_if;
    logic clk;
    logic rst_n;

    // Entrada de control AXI-Lite
    logic [31:0] s_axi_awaddr;
    logic [3:0] s_axi_awlen;
    logic s_axi_awvalid;
    logic s_axi_awready;

    logic [31:0] s_axi_wdata;
    logic [3:0] s_axi_wstrb;
    logic s_axi_wvalid;
    logic s_axi_wready;

    logic [31:0] s_axi_rdata;
    logic [2:0] s_axi_rresp;
    logic s_axi_rvalid;
    logic s_axi_rready;

    // Salida del flujo AXI-Lite
    logic [31:0] reg_data;
    logic reg_write;
    logic reg_read;

    modport s_axi_lite (
        input clk,
        input rst_n,

        output s_axi_awaddr,
        output s_axi_awlen,
        output s_axi_awvalid,
        input s_axi_awready,

        output s_axi_wdata,
        output s_axi_wstrb,
        output s_axi_wvalid,
        input s_axi_wready,

        input s_axi_rdata,
        input s_axi_rresp,
        input s_axi_rvalid,
        output s_axi_rready
    );

    modport regs (
        input clk,
        input rst_n,

        input reg_write,
        input [31:0] reg_data,
        input reg_read
    );
endinterface

// Módulo captura_adc: captura datos de un AD7476A en modo SPI.
module captura_adc(
    // Entradas
    input  logic clk,
    input  logic rst_n,

    // Entrada de control AXI-Lite
    axi_lite_if.s_axi_lite s_axi_lite_0,

    // Salida del flujo AXI-Stream
    axis_if.m_axis m_axis,

    // Interrupción
    output logic irq,

    // ADC SPI
    input  logic adc_cs_n,
    input  logic adc_sclk,
    input  logic [11:0] adc_sdo1
);

    // Registros de captura
    logic [31:0] ctrl, divisor, periodo, longitud;
    logic [15:0] muestras, perdidas;

    // Estado del ADC SPI
    logic [2:0] estado;
    logic [3:0] cnt;
    logic [11:0] sr, sr1;
    logic cs_n, sclk, listo;
    logic tvalid, tdata, tlast;
    logic n_trama, cuenta_patron, perdida_set;

    // Entrada del ADC SPI
    logic [11:0] sdo;

    // Registros de control AXI-Lite
    axi_lite_if.registers regs (
        .clk(clk),
        .rst_n(rst_n),

        .aw_reg(2'd1),  // CTRL
        .w_dato({ctrl, divisor, periodo, longitud}),
        .w_strb(4'b1111),
        .b_resp(2'd0)   // OKAY

    );

    // Registros de captura del ADC SPI
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            estado <= 3'd0;
            cnt <= 4'd0;
            sr <= 12'd0;
            sr1 <= 12'd0;
            cs_n <= 1'b1;
            sclk <= 1'b1;
            listo <= 1'b0;
            tvalid <= 1'b0;
            tdata <= 16'd0;
            tlast <= 1'b0;
            n_trama <= 1'd0;
            cuenta_patron <= 12'd0;
            perdida_set <= 1'b0;
        end else begin
            // Procesar la escritura AXI-Lite en el registro CTRL
            if (regs.aw_reg == 2'd1 && regs.b_resp == 2'd0) begin
                ctrl <= {ctrl[15:8], regs.w_dato[7:0]};
                divisor <= regs.w_dato[23:16];
                periodo <= regs.w_dato[47:24];
                longitud <= regs.w_dato[63:48];
            end

            // Procesar la conversión del ADC SPI
            case (estado)
                3'd0: begin
                    if (!cs_n && !sclk) begin
                        cs_n <= 1'b0;
                        cnt <= 4'd0;
                        sr <= 12'd0;
                        sr1 <= 12'd0;
                        sdo <= 12'd0; // Se cambia el tamaño de SDO a 12 bits
                    end else if (cnt == 16'd16) begin
                        cs_n <= 1'b1;
                        listo <= 1'b1;
                    end else if (!cs_n && sclk) begin
                        sdo <= sr[11];
                        sr <= {sr[10:0], 1'b0};
                        cnt <= cnt + 4'd1;
                    end
                end

                3'd1: begin
                    if (sclk) begin
                        sdo <= sr1[11];
                        sr1 <= {sr1[10:0], 1'b0};
                    end else if (!cs_n && !sclk) begin
                        cs_n <= 1'b0;
                        cnt <= 4'd0;
                        sr <= 12'd0;
                        sr1 <= 12'd0;
                        sdo <= 12'd0; // Se cambia el tamaño de SDO a 12 bits
                    end else if (cnt == 16'd16) begin
                        cs_n <= 1'b1;
                        listo <= 1'b1;
                    end
                end

                default: ;
            endcase

            // Procesar la salida del flujo AXI-Stream
            if (listo && ctrl[3]) begin
                tvalid <= 1'b1;
                n_trama <= n_trama + 1;
                if (n_trama == longitud) begin
                    tlast <= 1'b1;
                end else if (!cuenta_patron) begin
                    tdata <= sr;
                    cuenta_patron <= cuenta_patron + 1;
                end else begin
                    tdata <= {16'd0, sr1};
                    n_trama <= n_trama + 1;
                end
            end

            // Procesar la interrupción
            if (listo && ctrl[3] && n_trama == longitud) begin
                irq <= 1'b1;
            end else begin
                irq <= 1'b0;
            end

            // Procesar el temporizador
            if (!cs_n && !sclk) begin
                estado <= 3'd0;
                cnt <= 4'd0;
                sr <= 12'd0;
                sr1 <= 12'd0;
                cs_n <= 1'b0;
                sclk <= 1'b1;
            end else if (cnt == 16'd16) begin
                estado <= 3'd1;
                cs_n <= 1'b1;
                listo <= 1'b1;
            end else if (!cs_n && sclk) begin
                cnt <= cnt + 4'd1;
            end

            // Procesar el registro de pérdidas
            if (ctrl[3] && n_trama == longitud) begin
                perdida_set <= 1'b1;
            end else begin
                perdida_set <= 1'b0;
            end
        end
    end

    assign m_axis.tdata = tdata;
    assign m_axis.tvalid = tvalid;
    assign m_axis.tlast = tlast;

endmodule
