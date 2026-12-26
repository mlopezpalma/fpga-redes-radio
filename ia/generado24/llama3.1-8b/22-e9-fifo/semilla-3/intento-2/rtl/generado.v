module captura_adc(
    input wire clk,
    input wire rst,

    // AXI-Lite
    axi_lite_s s_axi_lite,
    output logic [31:0] s_axi_lite_rdata,
    output logic s_axi_lite_rvalid,
    output logic s_axi_lite_rready,

    // ADC
    input wire adc_cs_n,
    input wire adc_sclk,
    input wire [12:0] adc_sdo,

    // IRQ
    output logic irq,

    // AXI-Stream
    output logic m_axis_tvalid,
    output logic [15:0] m_axis_tdata,
    output logic m_axis_tlast,
    input wire m_axis_tready,

    // FIFO
    output logic [7:0] fifo_ocupacion,

    // Contadores
    output logic [31:0] muestras,
    output logic [31:0] perdidas
);

// Registro AXI-Lite
reg [31:0] regs [7:0];
reg [2:0] s_axi_lite_araddr;
reg s_axi_lite_arvalid, s_axi_lite_arready;
reg s_axi_lite_raddr;
reg s_axi_lite_rvalid, s_axi_lite_rready;

// Flujo AXI-Stream
logic m_axis_tvalid_reg, m_axis_tdata_reg [15:0], m_axis_tlast_reg;
logic m_axis_tready_reg;

// FIFO de 8 muestras
logic [7:0] fifo_data [7:0];
logic fifo_ocupacion_reg;

assign s_axi_lite_rdata = regs[s_axi_lite_araddr[2]];
assign s_axi_lite_rvalid = s_axi_lite_rvalid_reg;
assign s_axi_lite_rready = s_axi_lite_rready_reg;

// Modelo de ADC
reg [12:0] adc_data;
logic [7:0] fifo_ocupacion_modelo;

// Contadores
reg [31:0] muestras_reg, perdidas_reg;

always @(posedge clk) begin
    if (rst) begin
        s_axi_lite_araddr <= 3'd0;
        regs <= 32'd0;
        adc_data <= 12'd0;
        m_axis_tvalid_reg <= 0;
        m_axis_tdata_reg <= 16'd0;
        m_axis_tlast_reg <= 0;
        fifo_ocupacion_reg <= 8'd0;
        muestras_reg <= 32'd0;
        perdidas_reg <= 32'd0;
    end else begin
        // AXI-Lite
        if (s_axi_lite_arvalid && s_axi_lite_araddr == 3'd2) begin
            regs[s_axi_lite_araddr[2]] <= s_axi_lite_awdata;
            s_axi_lite_arready <= 1;
            s_axi_lite_raddr <= s_axi_lite_araddr[2];
        end else if (s_axi_lite_rvalid && s_axi_lite_raddr == 3'd2) begin
            s_axi_lite_rdata <= regs[s_axi_lite_raddr];
            s_axi_lite_rready <= 1;
        end

        // Flujo AXI-Stream
        if (m_axis_tvalid_reg) begin
            m_axis_tvalid <= m_axis_tvalid_reg;
            m_axis_tdata <= m_axis_tdata_reg;
            m_axis_tlast <= m_axis_tlast_reg;
        end else begin
            m_axis_tvalid <= 0;
            m_axis_tdata <= 16'd0;
            m_axis_tlast <= 0;
        end

        // FIFO de 8 muestras
        if (fifo_ocupacion_reg < 7) begin
            fifo_data[fifo_ocupacion_reg] <= adc_data[11:0];
            fifo_ocupacion_reg <= fifo_ocupacion_reg + 1;
        end else begin
            perdidas_reg <= perdidas_reg + 1;
        end

        // Modelo de ADC
        if (adc_cs_n && ~adc_sclk) begin
            adc_data <= {1'b0, adc_data[11:1]};
        end else if (~adc_cs_n && adc_sclk) begin
            adc_data <= {1'b0, adc_data[11:1]} | (adc_data[12] << 11);
        end

        // Contadores
        muestras_reg <= muestras_reg + 1;
    end
end

// Modelo de ADC
always @* begin
    fifo_ocupacion_modelo = {8{1'b0}};
    for (int i = 7; i >= 0; i--) begin
        fifo_ocupacion_modelo[i] <= fifo_data[i];
    end
end

// IRQ
assign irq = perdidas_reg > 0;

// AXI-Stream
always @* begin
    m_axis_tvalid_reg = 1;
    if (m_axis_tready) begin
        m_axis_tdata_reg[15:8] <= fifo_ocupacion_modelo[7:0];
        m_axis_tlast_reg <= (fifo_ocupacion_modelo == 8'd7);
    end else begin
        m_axis_tvalid_reg <= 0;
        m_axis_tdata_reg <= 16'd0;
        m_axis_tlast_reg <= 0;
    end
end

// FIFO de 8 muestras
always @* begin
    fifo_ocupacion_reg = {8{1'b0}};
    for (int i = 7; i >= 0; i--) begin
        if (fifo_data[i] != 12'd0) begin
            fifo_ocupacion_reg[i] <= 1;
        end else begin
            fifo_ocupacion_reg[i] <= 0;
        end
    end
end

// Contadores
always @* begin
    muestras <= muestras_reg;
    perdidas <= perdidas_reg;
end

// Salida AXI-Stream
assign m_axis_tvalid = m_axis_tvalid_reg;
assign m_axis_tdata[15:8] = fifo_ocupacion_modelo[7:0];
assign m_axis_tlast = (fifo_ocupacion_modelo == 8'd7);

// FIFO de 8 muestras (para la salida AXI-Stream)
logic [7:0] fifo_data_out;

always @(posedge clk) begin
    if (m_axis_tvalid && m_axis_tready) begin
        fifo_data_out <= {fifo_ocupacion_modelo[7], m_axis_tdata[15]};
    end else begin
        fifo_data_out <= 8'd0;
    end
end

// IRQ
assign irq = perdidas_reg > 0;

// Contadores
always @* begin
    muestras <= muestras_reg;
    perdidas <= perdidas_reg;
end

endmodule
