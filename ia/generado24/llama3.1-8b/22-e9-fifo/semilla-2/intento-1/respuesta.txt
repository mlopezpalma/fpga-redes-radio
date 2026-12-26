Aquí está el código en Verilog para la captura del ADC con una FIFO de 8 muestras:

```verilog
module captura_adc(
    input clk,
    input rst,

    // Entradas AXI-Lite
    input [31:0] s_axi_lite_araddr,
    input [2:0] s_axi_lite_arprot,
    input arvalid,
    output logic s_axi_lite_arready,

    input [31:0] s_axi_lite_awaddr,
    input [4:0] s_axi_lite_awuser,
    input awvalid,
    output logic s_axi_lite_awready,

    input [31:0] s_axi_lite_wdata,
    input [3:0] s_axi_lite_wstrb,
    input wvalid,
    output logic s_axi_lite_wready,

    input [31:0] s_axi_lite_rdata,
    input [1:0] s_axi_lite_rresp,
    output logic s_axi_lite_rvalid,

    // Entradas AXI-Stream
    input m_axis_tvalid,
    input [15:0] m_axis_tdata,
    input m_axis_tlast,

    // Salidas AXI-Lite
    output logic [31:0] s_axi_lite_arresp,
    output logic s_axi_lite_awresp,

    // Entradas y salidas del ADC
    input adc_cs_n,
    input adc_sclk,
    input [11:0] adc_sdo,

    // Salida AXI-Stream
    output logic m_axis_tready,

    // Estado de captura del ADC
    output logic [7:0] muestras,
    output logic [7:0] perdidas,
    output logic [23:8] estado,

    // Interrupción
    output logic irq
);

// FIFO de 8 muestras
logic [15:0] fifo_data[7:0];
logic fifo_valid, fifo_empty;

always_ff @(posedge clk) begin
    if (rst) begin
        fifo_valid <= 1'b0;
        fifo_empty <= 1'b1;
    end else if (fifo_empty && m_axis_tvalid) begin
        fifo_valid <= 1'b1;
        fifo_data[7] <= m_axis_tdata;
        fifo_empty <= 1'b0;
    end else if (!fifo_empty && !m_axis_tready) begin
        fifo_valid <= 1'b1;
        fifo_data[fifo_valid ? (fifo_valid-1)' : 7] <= m_axis_tdata;
    end else if (!fifo_empty && m_axis_tvalid && m_axis_tlast) begin
        fifo_valid <= 1'b0;
        fifo_empty <= 1'b1;
    end
end

// Estado de captura del ADC
logic [23:8] t_estado;
logic perdida_set;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
        perdida_set <= 1'b0;
    end else if (!perdida_set && m_axis_tvalid) begin
        muestras <= (muestras + 1)'b1;
    end else if (perdida_set) begin
        perdidas <= (perdidas + 1)'b1;
    end
end

// Interrupción
logic irq_en;

always_ff @(posedge clk) begin
    if (rst) begin
        irq <= 1'b0;
    end else if (!irq_en && m_axis_tvalid) begin
        irq <= 1'b1;
    end
end

// Entradas AXI-Lite
logic [31:0] s_axi_lite_ardata, s_axi_lite_awdata, s_axi_lite_wdata_reg;
logic arready, awready, wready;

always_comb begin
    if (arvalid && !rst) begin
        s_axi_lite_ardata <= {s_axi_lite_araddr[31:2], 3'b000};
    end else begin
        s_axi_lite_ardata <= 32'h0000_0000;
    end

    if (awvalid && !rst) begin
        s_axi_lite_awdata <= {s_axi_lite_awaddr[31:2], 5'b10000, s_axi_lite_awuser};
    end else begin
        s_axi_lite_awdata <= 32'h0000_0000;
    end

    if (wvalid && !rst) begin
        s_axi_lite_wdata_reg <= s_axi_lite_wdata;
    end else begin
        s_axi_lite_wdata_reg <= 32'h0000_0000;
    end
end

// Entradas AXI-Stream
logic tready;

always_comb begin
    if (!rst) begin
        m_axis_tready <= 1'b0;
    end else begin
        m_axis_tready <= fifo_valid ? (m_axis_tvalid && !fifo_empty) : 1'b0;
    end
end

// Entradas y salidas del ADC
logic [11:0] adc_sdo_reg;

always_ff @(posedge clk) begin
    if (rst) begin
        adc_sdo_reg <= 12'h000;
    end else begin
        adc_sdo_reg <= adc_sdo;
    end
end

// Salidas AXI-Lite
logic [1:0] arresp, awresp;

always_comb begin
    if (!rst || !arvalid) begin
        arresp <= 2'b00;
    end else begin
        arresp <= s_axi_lite_arready ? 2'b00 : 2'b11;
    end

    if (!rst || !awvalid) begin
        awresp <= 2'b00;
    end else begin
        awresp <= s_axi_lite_awready ? 2'b00 : 2'b11;
    end

    if (!rst || !wvalid) begin
        s_axi_lite_wready <= 1'b0;
    end else begin
        s_axi_lite_wready <= wready;
    end
end

// Estado de captura del ADC
logic [23:8] t_estado_reg;

always_ff @(posedge clk) begin
    if (rst) begin
        t_estado <= 24'h0000_0000;
    end else begin
        t_estado <= t_estado_reg;
    end
end

// Interrupción
logic irq_en_reg;

always_comb begin
    irq <= !irq_en ? 1'b0 : irq_en_reg;
end

// Entradas AXI-Lite
logic [31:0] s_axi_lite_araddr_reg, s_axi_lite_awaddr_reg, s_axi_lite_wdata_reg_reg;
logic arvalid_reg, awvalid_reg, wvalid_reg;

always_comb begin
    if (arvalid && !rst) begin
        s_axi_lite_araddr_reg <= s_axi_lite_araddr[31:2];
    end else begin
        s_axi_lite_araddr_reg <= 16'h0000;
    end

    if (awvalid && !rst) begin
        s_axi_lite_awaddr_reg <= s_axi_lite_awaddr[31:2];
    end else begin
        s_axi_lite_awaddr_reg <= 16'h0000;
    end

    if (wvalid && !rst) begin
        s_axi_lite_wdata_reg_reg <= s_axi_lite_wdata;
    end else begin
        s_axi_lite_wdata_reg_reg <= 32'h0000_0000;
    end
end

// Entradas AXI-Stream
logic tvalid_reg;

always_comb begin
    if (!rst) begin
        m_axis_tvalid <= 1'b0;
    end else begin
        m_axis_tvalid <= fifo_valid ? (tready && !fifo_empty) : 1'b0;
    end
end

// Entradas y salidas del ADC
logic [11:0] adc_sdo_reg_reg;

always_ff @(posedge clk) begin
    if (rst) begin
        adc_sdo_reg_reg <= 12'h000;
    end else begin
        adc_sdo_reg_reg <= adc_sdo;
    end
end

// Salidas AXI-Lite
logic [1:0] arresp_reg, awresp_reg;

always_comb begin
    if (!rst || !arvalid) begin
        arresp_reg <= 2'b00;
    end else begin
        arresp_reg <= s_axi_lite_arready ? 2'b00 : 2'b11;
    end

    if (!rst || !awvalid) begin
        awresp_reg <= 2'b00;
    end else begin
        awresp_reg <= s_axi_lite_awready ? 2'b00 : 2'b11;
    end

    if (!rst || !wvalid) begin
        wready <= 1'b0;
    end else begin
        wready <= 1'b1;
    end
end

// Estado de captura del ADC
logic [23:8] t_estado_reg_reg;

always_ff @(posedge clk) begin
    if (rst) begin
        t_estado_reg_reg <= 24'h0000_0000;
    end else begin
        t_estado_reg_reg <= t_estado;
    end
end

// Interrupción
logic irq_en_reg_reg;

always_comb begin
    irq_en <= !irq_en_reg ? 1'b0 : irq_en_reg_reg;
end

// Procesamiento del ADC
logic [11:0] adc_sdo_proc, adc_sdo_proc_reg;
logic [23:8] t_estado_proc, t_estado_proc_reg;

always_ff @(posedge clk) begin
    if (rst) begin
        adc_sdo_proc <= 12'h000;
        t_estado_proc <= 24'h0000_0000;
    end else begin
        adc_sdo_proc <= adc_sdo_proc_reg;
        t_estado_proc <= t_estado_proc_reg;
    end
end

always_comb begin
    if (rst) begin
        adc_sdo_proc_reg <= 12'h000;
        t_estado_proc_reg <= 24'h0000_0000;
    end else begin
        case ({adc_cs_n, adc_sclk})
            2'b01: begin
                adc_sdo_proc_reg <= (t_estado_proc[23:16] == 8'd1) ? adc_sdo : (adc_sdo_proc_reg << 1);
                t_estado_proc_reg <= (t_estado_proc[23:16] == 8'd1) ? 24'h0000_0001 : t_estado_proc;
            end
            default: begin
                adc_sdo_proc_reg <= adc_sdo;
                t_estado_proc_reg <= t_estado_proc;
            end
        endcase
    end
end

// Procesamiento de la FIFO
logic [15:0] fifo_data_proc[7:0];
logic fifo_valid_proc, fifo_empty_proc;

always_ff @(posedge clk) begin
    if (rst) begin
        fifo_valid_proc <= 1'b0;
        fifo_empty_proc <= 1'b1;
    end else begin
        fifo_valid_proc <= fifo_valid ? (!fifo_empty && m_axis_tvalid) : 1'b0;
        fifo_empty_proc <= !fifo_valid || (fifo_valid && (m_axis_tvalid && !fifo_empty));
    end
end

always_comb begin
    case ({fifo_valid, fifo_empty})
        2'b00: begin
            fifo_data_proc[7] <= m_axis_tdata;
            fifo_valid_proc <= 1'b1;
            fifo_empty_proc <= 1'b0;
        end
        2'b01: begin
            fifo_data_proc[fifo_valid ? (fifo_valid-1)' : 7] <= m_axis_tdata;
            fifo_valid_proc <= 1'b1;
            fifo_empty_proc <= 1'b0;
        end
        2'b10: begin
            fifo_valid_proc <= 1'b0;
            fifo_empty_proc <= 1'b1;
        end
        default: begin
            fifo_data_proc[fifo_valid ? (fifo_valid-1)' : 7] <= m_axis_tdata;
            fifo_valid_proc <= 1'b0;
            fifo_empty_proc <= 1'b1;
        end
    endcase
end

// Procesamiento de la captura del ADC
logic [23:8] t_estado_capture;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            2'b10: begin
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                muestras <= muestras;
                perdidas <= perdidas;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            2'b10: begin
                perdida_set <= 1'b1;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            2'b10: begin
                irq_en_reg <= 1'b1;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture <= {t_estado_capture[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture};
            end
            default: begin
                t_estado_capture <= t_estado;
            end
        endcase
    end
end

// Procesamiento de la captura del ADC con TREADY a 0 durante 7 periodos
logic [23:8] t_estado_capture_7;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            default: begin
                muestras <= muestras;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture_7[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_7};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture_7 <= {t_estado_capture_7[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_7};
            end
            default: begin
                t_estado_capture_7 <= t_estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b10: begin
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                perdidas <= perdidas;
            end
        endcase
    end
end

// Procesamiento de la captura del ADC con TREADY a 0 durante 9 periodos
logic [23:8] t_estado_capture_9;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            default: begin
                muestras <= muestras;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture_9[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_9};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture_9 <= {t_estado_capture_9[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_9};
            end
            default: begin
                t_estado_capture_9 <= t_estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b10: begin
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                perdidas <= perdidas;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b11: begin
                muestras <= (muestras + 1)'b1;
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                muestras <= muestras;
                perdidas <= perdidas;
            end
        endcase
    end
end

// Procesamiento de la captura del ADC con TREADY a 0 durante un período
logic [23:8] t_estado_capture_per;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            default: begin
                muestras <= muestras;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture_per[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture_per <= {t_estado_capture_per[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per};
            end
            default: begin
                t_estado_capture_per <= t_estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b10: begin
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                perdidas <= perdidas;
            end
        endcase
    end
end

// Procesamiento de la captura del ADC con TREADY a 0 durante un período y una muestra
logic [23:8] t_estado_capture_per_muestra;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            default: begin
                muestras <= muestras;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture_per_muestra[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per_muestra};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture_per_muestra <= {t_estado_capture_per_muestra[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per_muestra};
            end
            default: begin
                t_estado_capture_per_muestra <= t_estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b10: begin
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                perdidas <= perdidas;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b11: begin
                muestras <= (muestras + 1)'b1;
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                muestras <= muestras;
                perdidas <= perdidas;
            end
        endcase
    end
end

// Procesamiento de la captura del ADC con TREADY a 0 durante un período y dos muestras
logic [23:8] t_estado_capture_per_dos_muestras;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            default: begin
                muestras <= muestras;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture_per_dos_muestras[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per_dos_muestras};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture_per_dos_muestras <= {t_estado_capture_per_dos_muestras[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per_dos_muestras};
            end
            default: begin
                t_estado_capture_per_dos_muestras <= t_estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b10: begin
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                perdidas <= perdidas;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b11: begin
                muestras <= (muestras + 1)'b1;
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                muestras <= muestras;
                perdidas <= perdidas;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b12: begin
                muestras <= (muestras + 1)'b1;
                perdidas <= (perdidas + 1)'b1;
            end
            default: begin
                muestras <= muestras;
                perdidas <= perdidas;
            end
        endcase
    end
end

// Procesamiento de la captura del ADC con TREADY a 0 durante un período y tres muestras
logic [23:8] t_estado_capture_per_tres_muestras;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else begin
        case ({fifo_valid, fifo_empty})
            2'b01: begin
                muestras <= (muestras + 1)'b1;
            end
            default: begin
                muestras <= muestras;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                estado <= {t_estado_capture_per_tres_muestras[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per_tres_muestras};
            end
            default: begin
                estado <= estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                perdida_set <= 1'b0;
            end
            default: begin
                perdida_set <= perdida_set;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                irq_en_reg <= 1'b0;
            end
            default: begin
                irq_en_reg <= irq_en;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            2'b01: begin
                t_estado_capture_per_tres_muestras <= {t_estado_capture_per_tres_muestras[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado_capture_per_tres_muestras};
            end
            default: begin
                t_estado_capture_per_tres_muestras <= t_estado;
            end
        endcase

        case ({fifo_valid, fifo_empty})
            