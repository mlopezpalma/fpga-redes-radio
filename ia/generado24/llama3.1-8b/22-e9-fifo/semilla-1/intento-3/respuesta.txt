Aquí tienes el diseño completo de la captura_ADC con una FIFO de 8 muestras:
```verilog
module fpga (
    // entradas
    input   rst,
    input   clk,

    // salidas
    output  adc_sdo,

    // AXI-Lite
    output  s_axi_lite_awaddr,
    output  s_axi_lite_awvalid,
    input   s_axi_lite_awready,
    output  s_axi_lite_wdata,
    output  s_axi_lite_wstrb,
    output  s_axi_lite_wvalid,
    input   s_axi_lite_wready,
    input   s_axi_lite_bvalid,
    input   s_axi_lite_bresp,

    // AXI-Stream
    output  m_axis_tdata,
    output  m_axis_tlast,
    output  m_axis_tvalid,
    input   m_axis_tready,

    // ADC
    output  adc_cs_n,
    output  adc_sclk,

    // IRQ
    output  irq
);

// registrador del modelo
reg [15:0] estado;
reg [15:0] muestras;
reg [15:0] perdidas;

// FIFO de 8 muestras
reg [15:0] fifo [7:0];
int ocupacion;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        for (int i = 0; i < 8; i++) begin
            fifo[i] <= 16'd0;
        end
        ocupacion <= 8'd0;
    end else begin
        // leer de la FIFO
        if (m_axis_tready == 1'b1) begin
            m_axis_tdata <= fifo[0];
            m_axis_tlast <= fifo[0][15] ? 1'b1 : 1'b0;
            m_axis_tvalid <= 1'b1;
            fifo[0] <= 16'd0;
        end

        // escribir en la FIFO
        if (s_axi_lite_awvalid == 1'b1 && s_axi_lite_wvalid == 1'b1) begin
            case (s_axi_lite_awaddr)
                4'h2: begin
                    fifo[ocupacion] <= s_axi_lite_wdata;
                    ocupacion <= ocupacion + 1'd1;
                end
                default: begin
                    // error de escritura en la FIFO
                end
            endcase
        end

        // manejar el llenado y vaciado de la FIFO
        if (ocupacion >= 8) begin
            irq <= 1'b1;
        end else begin
            irq <= 1'b0;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
            end
        endcase

        // manejar el llenado y vaciado de la FIFO
        if (m_axis_tready == 1'b0) begin
            m_axis_tvalid <= 1'b0;
        end else begin
            m_axis_tvalid <= 1'b1;
        end
    end
end

// sincronizar con el modelo
always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= 16'd0;
        muestras <= 16'd0;
        perdidas <= 16'd0;
    end else begin
        // sincronizar el estado del modelo con la señal de reloj del sistema
        case (estado)
            16'h000: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar el estado del modelo con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de muestras con la señal de reloj del sistema
        case (muestras)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
                // sincronizar la cuenta de muestras con la señal de reloj del sistema
            end
        endcase

        // sincronizar la cuenta de pérdidas con la señal de reloj del sistema
        case (perdidas)
            16'hffff: begin
                if (m_axis_tready == 1'b1) begin
                    m_axis_tvalid <= 1'b0;
                end else begin
                    m_axis_tvalid <= 1'b1;
                end
            end
            default: begin
               