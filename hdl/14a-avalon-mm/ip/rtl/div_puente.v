// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 14a-avalon-mm: puentes entre el bus de cada envoltorio y el bus nativo del núcleo (avalon). Una petición a la vez.

// AXI4-Lite esclavo → petición
module div_desde_axi (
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

// Wishbone esclavo → petición
module div_desde_wb (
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

// petición → Avalon-MM maestro (el bus nativo del núcleo); lectura con latencia fija 1
module div_hacia_avalon (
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
    output reg  [2:0]    m_address,
    output reg           m_read,
    output reg           m_write,
    output reg  [31:0]   m_writedata,
    output reg  [3:0]    m_byteenable,
    input  wire [31:0]   m_readdata,
    input  wire          m_waitrequest,
    input  wire          m_readdatavalid
);
    reg ocupado, leyendo;
    reg [3:0] faltan;
    assign q_listo = ~ocupado;
    wire acepta = (m_read | m_write) & ~m_waitrequest;
    always @(posedge clk) begin
        if (rst) begin
            ocupado <= 1'b0; leyendo <= 1'b0; r_val <= 1'b0; m_read <= 1'b0; m_write <= 1'b0; r_err <= 1'b0;
        end else begin
            r_val <= 1'b0;
            if (!ocupado && q_val) begin
                ocupado <= 1'b1; m_address <= q_adr; m_writedata <= q_dat; m_byteenable <= q_sel;
                m_read <= ~q_esc; m_write <= q_esc;
            end
            if (acepta) begin
                m_read <= 1'b0; m_write <= 1'b0;
                if (m_write) begin ocupado <= 1'b0; r_val <= 1'b1; r_dat <= 32'd0; end
                else begin leyendo <= 1'b1; faltan <= 4'd0; end
            end
            if (leyendo) begin
                if (faltan == 4'd0) begin leyendo <= 1'b0; ocupado <= 1'b0; r_val <= 1'b1; r_dat <= m_readdata; end
                else faltan <= faltan - 4'd1;
            end
        end
    end
endmodule
