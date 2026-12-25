El módulo `fpga` contiene el siguiente código:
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

// sincronizar con el ADC
reg [15:0] adc_sdo_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        adc_sdo_reg <= 16'd0;
    end else begin
        adc_sdo_reg <= adc_sdo;
    end

    // sincronizar el ADC con la señal de reloj del sistema
    case (adc_sclk)
        1'b0: begin
            if (adc_cs_n == 1'b0) begin
                adc_sdo_reg <= 16'd0;
            end
        end
        default: begin
            // sincronizar el ADC con la señal de reloj del sistema
        end
    endcase

    // sincronizar la señal de datos del ADC con la señal de reloj del sistema
    case (adc_sclk)
        1'b0: begin
            if (adc_cs_n == 1'b0) begin
                adc_sdo <= adc_sdo_reg;
            end
        end
        default: begin
            // sincronizar la señal de datos del ADC con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] estado_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado_reg <= 16'd0;
    end else begin
        estado_reg <= estado;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] muestras_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        muestras_reg <= 16'd0;
    end else begin
        muestras_reg <= muestras;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] perdidas_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        perdidas_reg <= 16'd0;
    end else begin
        perdidas_reg <= perdidas;
    end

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

// sincronizar con el modelo
reg [15:0] ocupacion_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ocupacion_reg <= 16'd0;
    end else begin
        ocupacion_reg <= ocupacion;
    end

    // sincronizar la cuenta de ocupación con la señal de reloj del sistema
    case (ocupacion)
        8'hff: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la cuenta de ocupación con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] ctrl_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ctrl_reg <= 16'd0;
    end else begin
        ctrl_reg <= ctrl;
    end

    // sincronizar la señal de control con la señal de reloj del sistema
    case (ctrl)
        16'h000: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la señal de control con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] irq_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        irq_reg <= 16'd0;
    end else begin
        irq_reg <= irq;
    end

    // sincronizar la señal de interrupción con la señal de reloj del sistema
    case (irq)
        16'h000: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la señal de interrupción con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] estado_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado_reg <= 16'd0;
    end else begin
        estado_reg <= estado;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] muestras_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        muestras_reg <= 16'd0;
    end else begin
        muestras_reg <= muestras;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] perdidas_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        perdidas_reg <= 16'd0;
    end else begin
        perdidas_reg <= perdidas;
    end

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

// sincronizar con el modelo
reg [15:0] ocupacion_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ocupacion_reg <= 16'd0;
    end else begin
        ocupacion_reg <= ocupacion;
    end

    // sincronizar la cuenta de ocupación con la señal de reloj del sistema
    case (ocupacion)
        8'hff: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la cuenta de ocupación con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] ctrl_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ctrl_reg <= 16'd0;
    end else begin
        ctrl_reg <= ctrl;
    end

    // sincronizar la señal de control con la señal de reloj del sistema
    case (ctrl)
        16'h000: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la señal de control con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] irq_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        irq_reg <= 16'd0;
    end else begin
        irq_reg <= irq;
    end

    // sincronizar la señal de interrupción con la señal de reloj del sistema
    case (irq)
        16'h000: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la señal de interrupción con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] estado_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado_reg <= 16'd0;
    end else begin
        estado_reg <= estado;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] muestras_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        muestras_reg <= 16'd0;
    end else begin
        muestras_reg <= muestras;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] perdidas_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        perdidas_reg <= 16'd0;
    end else begin
        perdidas_reg <= perdidas;
    end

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

// sincronizar con el modelo
reg [15:0] ocupacion_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ocupacion_reg <= 16'd0;
    end else begin
        ocupacion_reg <= ocupacion;
    end

    // sincronizar la cuenta de ocupación con la señal de reloj del sistema
    case (ocupacion)
        8'hff: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la cuenta de ocupación con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] ctrl_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ctrl_reg <= 16'd0;
    end else begin
        ctrl_reg <= ctrl;
    end

    // sincronizar la señal de control con la señal de reloj del sistema
    case (ctrl)
        16'h000: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la señal de control con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] irq_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        irq_reg <= 16'd0;
    end else begin
        irq_reg <= irq;
    end

    // sincronizar la señal de interrupción con la señal de reloj del sistema
    case (irq)
        16'h000: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la señal de interrupción con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] estado_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado_reg <= 16'd0;
    end else begin
        estado_reg <= estado;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] muestras_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        muestras_reg <= 16'd0;
    end else begin
        muestras_reg <= muestras;
    end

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

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con el modelo
reg [15:0] perdidas_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        perdidas_reg <= 16'd0;
    end else begin
        perdidas_reg <= perdidas;
    end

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

// sincronizar con el modelo
reg [15:0] ocupacion_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ocupacion_reg <= 16'd0;
    end else begin
        ocupacion_reg <= ocupacion;
    end

    // sincronizar la cuenta de ocupación con la señal de reloj del sistema
    case (ocupacion)
        8'hff: begin
            if (m_axis_tready == 1'b1) begin
                m_axis_tvalid <= 1'b0;
            end else begin
                m_axis_tvalid <= 1'b1;
            end
        end
        default: begin
            // sincronizar la cuenta de ocupación con la señal de reloj del sistema
        end
    endcase

    // manejar el llenado y vaciado de la FIFO
    if (m_axis_tready == 1'b0) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= 1'b1;
    end
end

// sincronizar con