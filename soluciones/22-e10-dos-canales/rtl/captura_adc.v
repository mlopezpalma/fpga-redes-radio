// 22-e10-dos-canales: 22a con dos canales (ejercicio 10). Con CTRL[3] = 1
// salen las dos muestras alternadas; el bit 15 de TDATA marca el canal 1.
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
    output reg  [15:0] m_axis_tdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TVALID" *)
    output reg         m_axis_tvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TREADY" *)
    input  wire        m_axis_tready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:axis:1.0 M_AXIS TLAST" *)
    output reg         m_axis_tlast,
    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire        irq,
    output wire        adc_cs_n,
    output wire        adc_sclk,
    input  wire        adc_sdo,
    input  wire        adc_sdo1
);
    wire        en, patron, irq_en, dos, perdida, listo;
    wire [7:0]  divisor;
    wire [23:0] periodo;
    wire [15:0] longitud;
    wire [11:0] dato_adc, dato_adc1;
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
        .en(en), .patron(patron), .irq_en(irq_en), .dos(dos),
        .divisor(divisor),
        .periodo(periodo), .longitud(longitud), .perdida_set(perdida_set),
        .perdida(perdida), .muestras(muestras), .perdidas(perdidas));

    // temporizador de muestreo: un pulso cada PERIODO ciclos mientras EN
    reg  [23:0] t;
    wire        inicia = en & (t == 24'd0);
    always @(posedge clk)
        if (rst | ~en | (t + 24'd1 >= periodo)) t <= 24'd0;
        else t <= t + 24'd1;

    captura_spi spi (
        .clk(clk), .rst(rst), .inicia(inicia), .div(divisor), .sdo(adc_sdo),
        .sdo1(adc_sdo1), .dato1(dato_adc1),
        .cs_n(adc_cs_n), .sclk(adc_sclk), .listo(listo), .dato(dato_adc),
        .ocupado());

    // muestra: la del ADC o, en modo patrón, un contador de 12 bits
    reg  [11:0] cuenta_patron;
    wire [11:0] muestra = patron ? cuenta_patron : dato_adc;
    wire [11:0] muestra1 = patron ? ~cuenta_patron : dato_adc1;
    reg         pend;                    // la muestra del canal 1 espera
    reg  [11:0] pend_dato;
    wire        libre = ~m_axis_tvalid | m_axis_tready;
    reg  [15:0] n_trama;
    wire        ultima = ({1'b0, n_trama} + 17'd1 >= {1'b0, longitud});

    // salida AXI-Stream con un registro: el canal 0 sale al llegar la
    // conversión y el 1 en cuanto el registro queda libre; si llega otra
    // conversión con el registro ocupado o el canal 1 pendiente, se pierde
    always @(posedge clk) begin
        perdida_set <= 1'b0;
        if (rst) begin
            m_axis_tvalid <= 1'b0; m_axis_tdata <= 16'd0; m_axis_tlast <= 1'b0;
            muestras <= 32'd0; perdidas <= 32'd0; n_trama <= 16'd0;
            cuenta_patron <= 12'd0; pend <= 1'b0; pend_dato <= 12'd0;
        end else begin
            if (m_axis_tvalid & m_axis_tready) m_axis_tvalid <= 1'b0;
            if (listo & en) begin
                cuenta_patron <= cuenta_patron + 12'd1;
                if (~libre | pend) begin
                    perdidas <= perdidas + 32'd1; perdida_set <= 1'b1;
                end else begin
                    m_axis_tdata  <= {4'd0, muestra};
                    m_axis_tvalid <= 1'b1;
                    m_axis_tlast  <= ultima;
                    n_trama  <= ultima ? 16'd0 : n_trama + 16'd1;
                    muestras <= muestras + 32'd1;
                    pend <= dos; pend_dato <= muestra1;
                end
            end else if (pend & libre) begin
                m_axis_tdata  <= {4'b1000, pend_dato};
                m_axis_tvalid <= 1'b1;
                m_axis_tlast  <= ultima;
                n_trama  <= ultima ? 16'd0 : n_trama + 16'd1;
                muestras <= muestras + 32'd1;
                pend <= 1'b0;
            end
            if (~en) begin n_trama <= 16'd0; pend <= 1'b0; end
        end
    end
    assign irq = irq_en & perdida;
endmodule
