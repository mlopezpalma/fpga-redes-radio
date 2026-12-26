module puente_wb_axil(
    input  wire clk,
    input  wire rst,

    // Wishbone B4 clásico (esclavo)
    input  wire wb_cyc_i,
    input  wire wb_stb_i,
    input  wire wb_we_i,
    input  wire [5:0] wb_adr_i,
    input  wire wb_sel_i,
    input  wire [31:0] wb_dat_i,
    output reg [31:0] wb_dat_o,
    output wire wb_ack_o,
    output wire wb_err_o,

    // AxiLite maestro (21a)
    output reg m_awvalid,
    output reg m_wvalid,
    output reg m_bvalid,
    output reg m_arvalid,
    output reg m_rvalid,
    input  wire m_awready,
    input  wire m_wready,
    input  wire m_bready,
    input  wire m_arready,
    input  wire m_rready,

    // PWM (puerto de salida)
    output reg [31:0] pwm_o
);

// Variables para sincronizar Wishbone y AxiLite
reg aw_en, w_en;
reg ar_en;

// Conectar Wishbone a AxiLite
always @(posedge clk) begin
    if (rst) begin
        m_awvalid <= 1'b0;
        m_wvalid <= 1'b0;
        m_bvalid <= 1'b0;
        m_arvalid <= 1'b0;
        m_rvalid <= 1'b0;
    end else begin
        // Sincronizar Wishbone con AxiLite
        if (wb_stb_i) begin
            aw_en <= wb_adr_i[5];
            w_en <= ~wb_we_i;
            ar_en <= ~aw_en & ~w_en;
        end

        // Conectar AW y W a la vez (o AR)
        if (aw_en) begin
            m_awvalid <= 1'b1;
            m_awaddr <= wb_adr_i[5:0];
        end else if (w_en) begin
            m_wvalid <= 1'b1;
            m_wstrb <= wb_sel_i;
            m_wdata <= wb_dat_i;
        end else if (ar_en) begin
            m_arvalid <= 1'b1;
            m_araddr <= wb_adr_i[5:0];
        end

        // Actualizar ACK y ERR
        if (wb_stb_i && ~aw_en & ~w_en & ~ar_en) begin
            if (m_awready | m_wready | m_bvalid | m_arready | m_rvalid) begin
                wb_ack_o <= 1'b1;
                wb_err_o <= 1'b0;
            end else begin
                wb_ack_o <= 1'b0;
                wb_err_o <= 1'b1; // SLVERR
            end
        end
    end
end

// Conectar AxiLite a PWM (puerto de salida)
always @(posedge clk) begin
    if (rst) pwm_o <= 'b0;
    else if (m_awvalid & m_wready) begin
        pwm_o <= m_wdata[31:0];
    end
end

// Puerto de entrada para el PWM
input wire [31:0] pwm_i;

// Conectar el puerto de entrada del PWM a la salida del puente
assign pwm_i = m_wdata[31:0];

endmodule

module pwm_axil(
    input  wire clk,
    input  wire rst,

    // AxiLite maestro (21a)
    output reg m_awvalid,
    output reg m_wvalid,
    output reg m_bvalid,
    output reg m_arvalid,
    output reg m_rvalid,
    input  wire m_awready,
    input  wire m_wready,
    input  wire m_bready,
    input  wire m_arready,
    input  wire m_rready,

    // PWM (puerto de entrada)
    input wire [31:0] pwm_i,

    // Puerto de salida para el PWM
    output reg [31:0] pwm_o
);

// Variables para sincronizar AxiLite con el PWM
reg en, periodo, cmp;

always @(posedge clk) begin
    if (rst) begin
        en <= 1'b0;
        periodo <= 'b0;
        cmp <= 'b0;
    end else begin
        // Sincronizar AxiLite con el PWM
        if (m_awvalid & m_wready) begin
            en <= m_wdata[31];
            periodo <= m_wdata[30:24];
            cmp <= m_wdata[23:16];
        end

        // Actualizar PWM
        if (en) begin
            pwm_o <= 32'd0;
            if (periodo != 'b0) begin
                if (cmp == 'b0) begin
                    pwm_o <= 32'd1;
                end else if (pwm_o == 32'd1) begin
                    pwm_o <= 32'd0;
                end
            end
        end
    end
end

// Conectar el puerto de salida del módulo pwm_axil a la variable pwm_o del módulo puente_wb_axil
assign pwm_o = pwm_i;

endmodule
