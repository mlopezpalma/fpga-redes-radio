// 22-e9-fifo: 22a con una FIFO de 8 muestras antes de M_AXIS (ejercicio 9).
// ESTADO[11:8] da la ocupación de la FIFO.
// Lee el ADC cada PERIODO ciclos, empaqueta las muestras en tramas de
// LONGITUD palabras AXI-Stream de 16 bits (TLAST en la última) para un
// AXI DMA, y cuenta las muestras perdidas si el flujo está parado.
// Interfaces para IP Integrator: S_AXI_LITE (por el nombre de los puertos),
// M_AXIS (por X_INTERFACE_INFO), reloj, reset alto e interrupción de nivel.
module captura_adc (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi_lite:M_AXIS" *)
    input  wire        clk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 rst RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
    input  wire        rst,
    input  wire [4:0]  s_axi_lite_awaddr,
    input  wire        s_axi_lite_awvalid,
    output wire        s_axi_lite_awready,
    input  wire [31:0] s_axi_lite_wdata,
    input  wire [3:0]  s_axi_lite_wstrb,
    input  wire        s_axi_lite_wvalid,
    output wire        s_axi_lite_wready,
    output wire [1:0]  s_axi_lite_bresp,
    output wire        s_axi_lite_bvalid,
    input  wire        s_axi_lite_bready,
    input  wire [4:0]  s_axi_lite_araddr,
    input  wire        s_axi_lite_arvalid,
    output wire        s_axi_lite_arready,
    output wire [31:0] s_axi_lite_rdata,
    output wire [1:0]  s_axi_lite_rresp,
    output wire        s_axi_lite_rvalid,
    input  wire        s_axi_lite_rready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TDATA" *)
    output wire [15:0] m_axis_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TVALID" *)
    output wire        m_axis_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TREADY" *)
    input  wire        m_axis_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TLAST" *)
    output wire        m_axis_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire        irq,
    output wire        adc_cs_n,
    output wire        adc_sclk,
    input  wire        adc_sdo
);
    wire        en, patron, irq_en, perdida, listo;
    wire [7:0]  divisor;
    wire [23:0] periodo;
    wire [15:0] longitud;
    wire [11:0] dato_adc;
    reg  [31:0] muestras, perdidas;
    reg         perdida_set;

    captura_regs regs (
        .clk(clk), .rst(rst),
        .s_axi_lite_awaddr(s_axi_lite_awaddr),
        .s_axi_lite_awvalid(s_axi_lite_awvalid),
        .s_axi_lite_awready(s_axi_lite_awready),
        .s_axi_lite_wdata(s_axi_lite_wdata), .s_axi_lite_wstrb(s_axi_lite_wstrb),
        .s_axi_lite_wvalid(s_axi_lite_wvalid),
        .s_axi_lite_wready(s_axi_lite_wready),
        .s_axi_lite_bresp(s_axi_lite_bresp), .s_axi_lite_bvalid(s_axi_lite_bvalid),
        .s_axi_lite_bready(s_axi_lite_bready),
        .s_axi_lite_araddr(s_axi_lite_araddr),
        .s_axi_lite_arvalid(s_axi_lite_arvalid),
        .s_axi_lite_arready(s_axi_lite_arready),
        .s_axi_lite_rdata(s_axi_lite_rdata), .s_axi_lite_rresp(s_axi_lite_rresp),
        .s_axi_lite_rvalid(s_axi_lite_rvalid),
        .s_axi_lite_rready(s_axi_lite_rready),
        .en(en), .patron(patron), .irq_en(irq_en), .divisor(divisor),
        .periodo(periodo), .longitud(longitud), .perdida_set(perdida_set),
        .perdida(perdida), .muestras(muestras), .perdidas(perdidas),
        .ocupacion(n_fifo));

    // temporizador de muestreo: un pulso cada PERIODO ciclos mientras EN
    reg  [23:0] t;
    wire        inicia = en & (t == 24'd0);
    always @(posedge clk)
        if (rst | ~en | (t + 24'd1 >= periodo)) t <= 24'd0;
        else t <= t + 24'd1;

    captura_spi spi (
        .clk(clk), .rst(rst), .inicia(inicia), .div(divisor), .sdo(adc_sdo),
        .cs_n(adc_cs_n), .sclk(adc_sclk), .listo(listo), .dato(dato_adc),
        .ocupado());

    // muestra: la del ADC o, en modo patrón, un contador de 12 bits
    reg  [11:0] cuenta_patron;
    wire [11:0] muestra = patron ? cuenta_patron : dato_adc;
    reg  [15:0] n_trama;
    wire        ultima = ({1'b0, n_trama} + 17'd1 >= {1'b0, longitud});

    // FIFO de 8 palabras {TLAST, TDATA}: M_AXIS sale de la cabeza; una
    // muestra se pierde solo si la FIFO está llena y no se vacía en ese ciclo
    reg  [16:0] mem [0:7];
    reg  [2:0]  pl, pe;                 // punteros de lectura y escritura
    reg  [3:0]  n_fifo;
    wire        sale = (n_fifo != 4'd0) & m_axis_tready;
    wire        entra = listo & en & ((n_fifo != 4'd8) | sale);
    assign m_axis_tvalid = (n_fifo != 4'd0);
    assign {m_axis_tlast, m_axis_tdata} = mem[pl];
    always @(posedge clk) begin
        perdida_set <= 1'b0;
        if (rst) begin
            pl <= 3'd0; pe <= 3'd0; n_fifo <= 4'd0;
            muestras <= 32'd0; perdidas <= 32'd0; n_trama <= 16'd0;
            cuenta_patron <= 12'd0;
        end else begin
            if (sale) pl <= pl + 3'd1;
            if (listo & en) cuenta_patron <= cuenta_patron + 12'd1;
            if (entra) begin
                mem[pe] <= {ultima, 4'd0, muestra};
                pe <= pe + 3'd1;
                n_trama  <= ultima ? 16'd0 : n_trama + 16'd1;
                muestras <= muestras + 32'd1;
            end else if (listo & en) begin
                perdidas <= perdidas + 32'd1; perdida_set <= 1'b1;
            end
            n_fifo <= n_fifo + {3'd0, entra} - {3'd0, sale};
            if (~en) n_trama <= 16'd0;
        end
    end
    assign irq = irq_en & perdida;
endmodule
