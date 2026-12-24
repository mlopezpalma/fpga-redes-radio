// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 19a-acelerador-wb: puentes entre el bus de cada envoltorio y el bus nativo del núcleo (wishbone). Una petición a la vez.

// AXI4-Lite esclavo → petición
module punto_desde_axi (
    input  wire          clk,
    input  wire          rst,
    input  wire [4:0]    s_axi_awaddr,
    input  wire          s_axi_awvalid,
    output wire          s_axi_awready,
    input  wire [31:0]   s_axi_wdata,
    input  wire [3:0]    s_axi_wstrb,
    input  wire          s_axi_wvalid,
    output wire          s_axi_wready,
    output reg  [1:0]    s_axi_bresp,
    output reg           s_axi_bvalid,
    input  wire          s_axi_bready,
    input  wire [4:0]    s_axi_araddr,
    input  wire          s_axi_arvalid,
    output wire          s_axi_arready,
    output reg  [31:0]   s_axi_rdata,
    output reg  [1:0]    s_axi_rresp,
    output reg           s_axi_rvalid,
    input  wire          s_axi_rready,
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
    localparam LIBRE = 2'd0, PIDE = 2'd1, ESPERA = 2'd2, RESP = 2'd3;
    reg [1:0] estado;
    reg aw_ok, w_ok;
    assign s_axi_awready = (estado == LIBRE) & ~aw_ok;
    assign s_axi_wready  = (estado == LIBRE) & ~w_ok;
    assign s_axi_arready = (estado == LIBRE) & ~aw_ok & ~w_ok & ~(s_axi_awvalid | s_axi_wvalid);
    always @(posedge clk) begin
        if (rst) begin
            estado <= LIBRE; aw_ok <= 1'b0; w_ok <= 1'b0; q_val <= 1'b0;
            s_axi_bvalid <= 1'b0; s_axi_rvalid <= 1'b0; s_axi_bresp <= 2'b00; s_axi_rresp <= 2'b00;
        end else case (estado)
            LIBRE: begin
                if (s_axi_awvalid & s_axi_awready) begin aw_ok <= 1'b1; q_adr <= s_axi_awaddr[4:2]; end
                if (s_axi_wvalid & s_axi_wready) begin w_ok <= 1'b1; q_dat <= s_axi_wdata; q_sel <= s_axi_wstrb; end
                if (aw_ok & w_ok) begin
                    q_val <= 1'b1; q_esc <= 1'b1; estado <= PIDE; aw_ok <= 1'b0; w_ok <= 1'b0;
                end else if (s_axi_arvalid & s_axi_arready) begin
                    q_val <= 1'b1; q_esc <= 1'b0; q_adr <= s_axi_araddr[4:2]; q_sel <= 4'hF; estado <= PIDE;
                end
            end
            PIDE: if (q_listo) begin q_val <= 1'b0; estado <= ESPERA; end
            ESPERA: if (r_val) begin
                estado <= RESP;
                if (q_esc) begin s_axi_bvalid <= 1'b1; s_axi_bresp <= r_err ? 2'b10 : 2'b00; end
                else begin s_axi_rvalid <= 1'b1; s_axi_rdata <= r_dat; s_axi_rresp <= r_err ? 2'b10 : 2'b00; end
            end
            RESP: begin
                if (s_axi_bvalid & s_axi_bready) begin s_axi_bvalid <= 1'b0; estado <= LIBRE; end
                if (s_axi_rvalid & s_axi_rready) begin s_axi_rvalid <= 1'b0; estado <= LIBRE; end
            end
        endcase
    end
endmodule

// Avalon-MM agente (waitrequest; el dato vale cuando baja) → petición
module punto_desde_avalon (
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

// petición → Wishbone maestro (el bus nativo del núcleo)
module punto_hacia_wb (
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
    output reg           m_cyc,
    output reg           m_stb,
    output reg           m_we,
    output reg  [2:0]    m_adr,
    output reg  [3:0]    m_sel,
    output reg  [31:0]   m_dat_w,
    input  wire [31:0]   m_dat_r,
    input  wire          m_ack,
    input  wire          m_err
);
    assign q_listo = ~m_cyc;
    always @(posedge clk) begin
        if (rst) begin
            m_cyc <= 1'b0; m_stb <= 1'b0; r_val <= 1'b0; r_err <= 1'b0;
        end else begin
            r_val <= 1'b0;
            if (!m_cyc && q_val) begin
                m_cyc <= 1'b1; m_stb <= 1'b1; m_we <= q_esc; m_adr <= q_adr; m_sel <= q_sel; m_dat_w <= q_dat;
            end else if (m_cyc && (m_ack || m_err)) begin
                m_cyc <= 1'b0; m_stb <= 1'b0; r_val <= 1'b1; r_dat <= m_dat_r; r_err <= m_err;
            end
        end
    end
endmodule
