// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 30a-i2s: la IP «Maestro I2S estéreo» sin bus: registros, flujos e interrupción alrededor del
// núcleo i2s. Los envoltorios i2s_axi, i2s_avalon y i2s_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module i2s_ip #(
    parameter DIV = 4
) (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [1:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [1:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    input  wire          s_tx_valid,
    output wire          s_tx_ready,
    input  wire [47:0]   s_tx_data,
    output wire          m_rx_valid,
    input  wire          m_rx_ready,
    output wire [47:0]   m_rx_data,
    output wire          irq,
    output wire          bclk,
    output wire          lrck,
    output wire          sd_out,
    input  wire          sd_in
);
    localparam W = 24;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [23:0] n_izq;
    wire [23:0] n_der;
    wire n_pide;
    wire n_bclk;
    wire n_lrck;
    wire n_sd_out;
    wire n_sd_in;
    wire [23:0] n_izq_rx;
    wire [23:0] n_der_rx;
    wire n_val_rx;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h30A00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_subd;
    reg  c_estado_desb;
    wire [2:0] c_estado_ocup_tx;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [4:0] f_rx_ocupacion;
    wire f_rx_desborde;
    wire [2:0] f_tx_ocupacion;
    wire f_tx_subdesborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_subd = f_tx_subdesborde;
    wire ps_c_estado_desb = f_rx_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_subd <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_subd <= (c_estado_subd & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_subd;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_en};   // CTRL
            2'd2: rd_data = {21'd0, c_estado_ocup_tx, 6'd0, c_estado_desb, c_estado_subd};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocup_tx = f_tx_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada tx
    wire [47:0] g_tx_dout;
    wire g_tx_llena, g_tx_vacia;
    i2s_fifo #(.W(48), .AW(2)) fifo_tx (
        .clk(clk), .rst(rst), .push(s_tx_valid & s_tx_ready), .din({s_tx_data}), .full(g_tx_llena),
        .pop(n_pide), .dout(g_tx_dout), .empty(g_tx_vacia), .count(f_tx_ocupacion));
    assign f_tx_subdesborde = n_pide & g_tx_vacia;
    assign s_tx_ready = ~g_tx_llena;
    assign n_izq = g_tx_dout[23:0];
    assign n_der = g_tx_dout[47:24];
    // ---- flujo de salida rx
    wire [47:0] e_rx = {n_der_rx, n_izq_rx};
    wire [47:0] d_rx = e_rx;
    wire [47:0] f_rx_din = {d_rx};
    wire [47:0] f_rx_dout;
    wire f_rx_llena, f_rx_vacia;
    assign f_rx_desborde = n_val_rx & f_rx_llena;
    i2s_fifo #(.W(48), .AW(4)) fifo_rx (
        .clk(clk), .rst(rst_nucleo), .push(n_val_rx), .din(f_rx_din), .full(f_rx_llena),
        .pop(m_rx_ready), .dout(f_rx_dout), .empty(f_rx_vacia), .count(f_rx_ocupacion));
    assign m_rx_valid = ~f_rx_vacia;
    assign m_rx_data = f_rx_dout[47:0];
    assign irq = (c_estado_subd & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);
    assign bclk = n_bclk;
    assign lrck = n_lrck;
    assign sd_out = n_sd_out;
    assign n_sd_in = sd_in;

    i2s #(.W(W), .DIV(DIV)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .izq(n_izq),
        .der(n_der),
        .pide(n_pide),
        .bclk(n_bclk),
        .lrck(n_lrck),
        .sd_out(n_sd_out),
        .sd_in(n_sd_in),
        .izq_rx(n_izq_rx),
        .der_rx(n_der_rx),
        .val_rx(n_val_rx)
    );
endmodule
