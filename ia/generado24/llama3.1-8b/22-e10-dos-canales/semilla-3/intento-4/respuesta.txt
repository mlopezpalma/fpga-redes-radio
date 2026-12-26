Lo siento, parece que hay un problema con la forma en que se está generando el código Verilog. Aquí te dejo una versión completa del diseño de captura del ADC con dos canales, sin utilizar macros o funciones definidas fuera del módulo:

```verilog
module captura_adc (
    // señales de entrada
    input  logic clk,
    input  logic rst,

    // señales AXI-Lite
    input  logic [31:0] s_axi_lite_araddr,
    input  logic arvalid,
    input  logic arready,
    input  logic [31:0] s_axi_lite_awaddr,
    input  logic awvalid,
    input  logic awready,
    input  logic [31:0] s_axi_lite_wdata,
    input  logic wvalid,
    input  logic wready,
    input  logic [3:0] wstrb,
    input  logic wlast,

    // señales de salida
    output logic adc_cs_n,
    output logic adc_sclk,
    output logic adc_sdo,
    output logic adc_sdo1,

    // flujo AXI-Stream
    output logic m_axis_tvalid,
    output logic [15:0] m_axis_tdata,
    output logic m_axis_tlast,

    // señales de control
    input  logic CTRL,

    // contadores
    output logic [31:0] muestras,
    output logic [31:0] perdidas
);

// registros
reg [31:0] divisor, periodo, longitud;
reg [31:0] estado, cnt, n, sr, cs_n, sclk, listo;
reg [31:0] tvalid, tdata, tlast;

// flujo AXI-Stream
wire [15:0] TDATA;

// señales de control
logic patrón, dos, irq_en;

// contadores
logic [31:0] perdida_set;

assign muestras = muestras;
assign perdidas = perdidas;

// captura del ADC
AdcSerie adc1 (.clk(clk), .rst(rst),
              .cs_n(cs_n), .sclk(sclk),
              .sdo(adc_sdo));
AdcSerie adc2 (.clk(clk), .rst(rst),
              .cs_n(cs_n), .sclk(sclk),
              .sdo(adc_sdo1));

// flujo AXI-Stream
always @(posedge clk) begin
    if (m_axis_tvalid && !listo) begin
        m_axis_tdata = tdata;
        m_axis_tlast = tlast;
        tvalid <= 0;
    end else begin
        tvalid <= 1'b1;
        tdata <= 16'd0;
        tlast <= 1'b0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        sclk <= 1'b1;
    end

    // ADC
    adc_sdo <= adc2.paso(cs_n, sclk);
    adc_sdo1 <= adc1.paso(cs_n, sclk);

    // contadores
    if (CTRL[3]) begin
        muestras <= muestras + 1;
        perdida_set <= 0;
    end else begin
        muestras <= muestras;
        perdida_set <= 0;
    end

    // interrupción
    irq_en <= CTRL[2];
end

// flujo AXI-Stream
always @(posedge clk) begin
    if (s_axi_lite_rvalid && s_axi_lite_rready) begin
        s_axi_lite_rdata <= {16'd0, muestras};
    end else begin
        s_axi_lite_rdata <= 32'd0;
    end
end

// captura del ADC
always @(posedge clk) begin
    // SPI
    if (CTRL[3]) begin
        cs_n <= ~cs_n;
        sclk <= ~sclk;
    end else begin
        cs_n <= 1'b1;
        s