// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 22a-registrador-adc: puentes entre el bus de cada envoltorio y el bus nativo del núcleo (axi4lite). Una petición a la vez.

// Avalon-MM agente (waitrequest; el dato vale cuando baja) → petición
module registrador_desde_avalon (
    input  wire          clk,
    input  wire          rst,
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    output wire          avs_waitrequest,
    output reg           q_val,
    input  wire          q_listo,
    output reg           q_esc,
    output reg  [2:0]    q_adr,
    output reg  [31:0]   q_dat,
    output reg  [3:0]    q_sel,
    input  wire          r_val,
    input  wire [31:0]   r_dat,
    input  wire          r_err
);
    reg pend, hecho;
    assign avs_waitrequest = ~hecho;
    always @(posedge clk) begin
        if (rst) begin
            pend <= 1'b0; hecho <= 1'b0; q_val <= 1'b0;
        end else begin
            hecho <= 1'b0;
            if (!pend && !hecho && (avs_read | avs_write)) begin
                pend <= 1'b1; q_val <= 1'b1; q_esc <= avs_write; q_adr <= avs_address;
                q_dat <= avs_writedata; q_sel <= avs_byteenable;
            end else if (pend) begin
                if (q_listo) q_val <= 1'b0;
                if (!q_val && r_val) begin
                    pend <= 1'b0; hecho <= 1'b1; avs_readdata <= r_dat;
                end
            end
        end
    end
endmodule

// Wishbone esclavo → petición
module registrador_desde_wb (
    input  wire          clk,
    input  wire          rst,
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [2:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
    output reg           q_val,
    input  wire          q_listo,
    output reg           q_esc,
    output reg  [2:0]    q_adr,
    output reg  [31:0]   q_dat,
    output reg  [3:0]    q_sel,
    input  wire          r_val,
    input  wire [31:0]   r_dat,
    input  wire          r_err
);
    reg pend;
    always @(posedge clk) begin
        if (rst) begin
            pend <= 1'b0; q_val <= 1'b0; wb_ack_o <= 1'b0; wb_err_o <= 1'b0;
        end else begin
            wb_ack_o <= 1'b0; wb_err_o <= 1'b0;
            if (!pend && wb_cyc_i && wb_stb_i && !wb_ack_o && !wb_err_o) begin
                pend <= 1'b1; q_val <= 1'b1; q_esc <= wb_we_i; q_adr <= wb_adr_i; q_dat <= wb_dat_i; q_sel <= wb_sel_i;
            end else if (pend) begin
                if (q_listo) q_val <= 1'b0;
                if (!q_val && r_val) begin
                    pend <= 1'b0; wb_dat_o <= r_dat; wb_ack_o <= ~r_err; wb_err_o <= r_err;
                end
            end
        end
    end
endmodule

// petición → AXI4-Lite maestro (el bus nativo del núcleo)
module registrador_hacia_axi (
    input  wire          clk,
    input  wire          rst,
    input  wire          q_val,
    output wire          q_listo,
    input  wire          q_esc,
    input  wire [2:0]    q_adr,
    input  wire [31:0]   q_dat,
    input  wire [3:0]    q_sel,
    output reg           r_val,
    output reg  [31:0]   r_dat,
    output reg           r_err,
    output reg  [4:0]    m_awaddr,
    output reg           m_awvalid,
    input  wire          m_awready,
    output reg  [31:0]   m_wdata,
    output reg  [3:0]    m_wstrb,
    output reg           m_wvalid,
    input  wire          m_wready,
    input  wire [1:0]    m_bresp,
    input  wire          m_bvalid,
    output reg           m_bready,
    output reg  [4:0]    m_araddr,
    output reg           m_arvalid,
    input  wire          m_arready,
    input  wire [31:0]   m_rdata,
    input  wire [1:0]    m_rresp,
    input  wire          m_rvalid,
    output reg           m_rready
);
    reg ocupado;
    assign q_listo = ~ocupado;
    always @(posedge clk) begin
        if (rst) begin
            ocupado <= 1'b0; r_val <= 1'b0; m_awvalid <= 1'b0; m_wvalid <= 1'b0; m_bready <= 1'b0;
            m_arvalid <= 1'b0; m_rready <= 1'b0;
        end else begin
            r_val <= 1'b0;
            if (!ocupado && q_val) begin
                ocupado <= 1'b1;
                if (q_esc) begin
                    m_awaddr <= {q_adr, 2'b00}; m_awvalid <= 1'b1; m_wdata <= q_dat; m_wstrb <= q_sel;
                    m_wvalid <= 1'b1; m_bready <= 1'b1;
                end else begin
                    m_araddr <= {q_adr, 2'b00}; m_arvalid <= 1'b1; m_rready <= 1'b1;
                end
            end
            if (m_awvalid & m_awready) m_awvalid <= 1'b0;
            if (m_wvalid & m_wready) m_wvalid <= 1'b0;
            if (m_arvalid & m_arready) m_arvalid <= 1'b0;
            if (m_bready & m_bvalid) begin
                m_bready <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_err <= m_bresp[1]; r_dat <= 32'd0;
            end
            if (m_rready & m_rvalid) begin
                m_rready <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_err <= m_rresp[1]; r_dat <= m_rdata;
            end
        end
    end
endmodule
