// Puente AXI4-Lite a Wishbone B4 clásico y PWM de 21a por Wishbone.
module puente_wb_axil(
    input  wire clk,
    input  wire rst,

    // Maestro AXI4-Lite
    output logic m_awvalid,
    output logic [31:0] m_awaddr,
    output logic [3:0] m_awprot,
    output logic m_awready,

    output logic m_wvalid,
    output logic [31:0] m_wdata,
    output logic [3:0] m_wstrb,
    output logic m_wready,

    input  wire m_bvalid,
    input  wire [1:0] m_bresp, // SLVERR es 2'b01
    input  wire m_bready,

    output logic m_arvalid,
    output logic [31:0] m_araddr,
    output logic [3:0] m_arprot,
    output logic m_arready,

    input  wire m_rvalid,
    input  wire [31:0] m_rdata,
    input  wire m_rresp, // SLVERR es 2'b01
    input  wire m_rready,

    // Esclavo Wishbone B4 clásico
    output logic wb_cyc_o,
    output logic wb_stb_o,
    output logic wb_we_o,
    output logic [5:0] wb_adr_o,
    output logic wb_sel_o,
    output logic wb_dat_o,
    input  wire wb_dat_i,

    output logic wb_ack_o,
    output logic wb_err_o
);

// Maestro AXI4-Lite
logic m_awready_int;
logic m_wready_int;
logic m_arready_int;

assign m_awvalid = 1'b1;
assign m_awaddr = 'h0000; // dirección base del esclavo Wishbone B4 clásico
assign m_awprot = 4'b0010; // protección de lectura y escritura
assign m_wvalid = 1'b1;
assign m_wdata = wb_dat_i;
assign m_wstrb = wb_sel_i;
assign m_arvalid = 1'b1;
assign m_araddr = 'h0000; // dirección base del esclavo Wishbone B4 clásico
assign m_arprot = 4'b0010; // protección de lectura y escritura

// Esclavo Wishbone B4 clásico
logic wb_cyc_int;
logic wb_stb_int;
logic wb_we_int;
logic [5:0] wb_adr_int;
logic wb_sel_int;

assign wb_dat_o = m_rdata;

always_comb begin
    // Maestro AXI4-Lite
    if (m_awvalid && !m_awready) begin
        m_awready <= 1'b1;
    end else if (!m_awvalid || m_awready) begin
        m_awready <= 1'b0;
    end

    if (m_wvalid && !m_wready) begin
        m_wready <= 1'b1;
    end else if (!m_wvalid || m_wready) begin
        m_wready <= 1'b0;
    end

    if (m_arvalid && !m_arready) begin
        m_arready <= 1'b1;
    end else if (!m_arvalid || m_arready) begin
        m_arready <= 1'b0;
    end

    // Esclavo Wishbone B4 clásico
    wb_cyc_int = m_awvalid || m_wvalid || m_arvalid;
    wb_stb_int = (wb_dat_i != 'h00000000);
    wb_we_int = m_wvalid && m_wstrb[0];
    wb_adr_int = m_awaddr[5:0] | m_araddr[5:0];
    wb_sel_int = m_wstrb;

    wb_ack_o <= m_bvalid;
    wb_err_o <= (m_bresp == 2'b01); // SLVERR
end

// PWM de 21a por Wishbone
logic pwm_o;

always_comb begin
    if (wb_cyc_i && wb_stb_i) begin
        wb_dat_o = m_rdata;
        wb_ack_o <= 1'b1;
    end else begin
        wb_ack_o <= 1'b0;
    end

    // PWM de 21a por Wishbone
    pwm_o <= m_rdata[31:24];
end

// Sincronización del reloj
always @(posedge clk) begin
    if (rst) begin
        wb_cyc_int <= 1'b0;
        wb_stb_int <= 1'b0;
        wb_we_int <= 1'b0;
        wb_adr_int <= 'h0000;
        wb_sel_int <= 1'b0;
        m_awready_int <= 1'b0;
        m_wready_int <= 1'b0;
        m_arready_int <= 1'b0;
    end else begin
        wb_cyc_int <= wb_cyc_i & ~wb_stb_i;
        wb_stb_int <= wb_stb_i;
        wb_we_int <= wb_we_i;
        wb_adr_int <= wb_adr_i[5:0];
        wb_sel_int <= wb_sel_i;

        m_awready_int <= m_awvalid ? m_awready : 1'b0;
        m_wready_int <= m_wvalid ? m_wready : 1'b0;
        m_arready_int <= m_arvalid ? m_arready : 1'b0;
    end
end

// Pasar a Wishbone B4 clásico y PWM de 21a por Wishbone
assign wb_cyc_o = wb_cyc_int & ~wb_stb_i;
assign wb_stb_o = wb_stb_int;
assign wb_we_o = wb_we_int;
assign wb_adr_o = wb_adr_int;
assign wb_sel_o = wb_sel_int;

// Definición del módulo pwm_wb
module pwm_wb(
    input  wire clk,
    output logic pwm_o
);

logic [31:0] pwm_reg;

always @(posedge clk) begin
    if (rst) begin
        pwm_reg <= 32'h00000000;
    end else begin
        // No se define la lógica para el PWM en este ejemplo
        pwm_reg <= pwm_reg;
    end

    pwm_o <= pwm_reg[31:24];
end

// Instancia del módulo pwm_wb
pwm_wb pwm_axil_pwm_wb(
    .clk(clk),
    .pwm_o(pwm_o)
);

// Pasar a PWM de 21a por Wishbone
assign pwm_wb.pwm_o = pwm_o;
