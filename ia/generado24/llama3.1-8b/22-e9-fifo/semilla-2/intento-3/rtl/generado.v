module captura_adc(
    input clk,
    input rst,

    // Entradas AXI-Lite
    input [31:0] s_axi_lite_araddr,
    input [2:0] s_axi_lite_arprot,
    input arvalid,
    output logic s_axi_lite_arready,

    input [31:0] s_axi_lite_awaddr,
    input [4:5] s_axi_lite_awuser,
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

logic [15:0] fifo_data[7:0];
logic fifo_valid, fifo_empty;

always_ff @(posedge clk) begin
    if (rst) begin
        fifo_valid <= 1'b0;
        fifo_empty <= 1'b1;
    end else if (!fifo_empty && m_axis_tvalid) begin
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

logic [23:8] t_estado;

always_ff @(posedge clk) begin
    if (rst) begin
        muestras <= 8'd0;
        perdidas <= 8'd0;
        estado <= 24'h0000_0000;
    end else if (!perdida_set && m_axis_tvalid) begin
        muestras <= (muestras + 1)'b1;
    end else if (perdida_set) begin
        perdidas <= (perdidas + 1)'b1;
    end
end

logic perdida_set;

always_ff @(posedge clk) begin
    if (rst) begin
        perdida_set <= 1'b0;
    end else if (!perdida_set && m_axis_tvalid) begin
        perdida_set <= 1'b1;
    end
end

logic irq_en;

always_ff @(posedge clk) begin
    if (rst) begin
        irq <= 1'b0;
    end else if (!irq_en && m_axis_tvalid) begin
        irq <= 1'b1;
    end
end

logic tready;

always_comb begin
    if (!rst) begin
        m_axis_tready <= 1'b0;
    end else begin
        m_axis_tready <= fifo_valid ? (m_axis_tvalid && !fifo_empty) : 1'b0;
    end
end

always_comb begin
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
            estado <= {t_estado[23:16], (perdida_set ? 8'd1 : 8'd0), t_estado};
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
            irq_en <= 1'b0;
        end
        default: begin
            irq_en <= irq_en;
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

always_ff @(posedge clk) begin
    if (rst) begin
        t_estado <= 24'h0000_0000;
    end else begin
        t_estado <= t_estado + 1;
    end
end
