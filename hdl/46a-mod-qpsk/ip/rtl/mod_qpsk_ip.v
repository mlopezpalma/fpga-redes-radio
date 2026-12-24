// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 46a-mod-qpsk: la IP «Modulador QPSK con raíz de coseno alzado» sin bus: registros, flujos e interrupción alrededor del
// núcleo mod_qpsk. Los envoltorios mod_qpsk_axi, mod_qpsk_avalon y mod_qpsk_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module mod_qpsk_ip (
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
    input  wire          s_d_valid,
    output wire          s_d_ready,
    input  wire [7:0]    s_d_data,
    output wire          m_iq_valid,
    input  wire          m_iq_ready,
    output wire [31:0]   m_iq_data
);
    localparam L = 4;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [1:0] n_d;
    wire n_pide;
    wire [15:0] n_i;
    wire [15:0] n_q;
    wire n_iq_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h46A00100;
    reg  c_ctrl_en;
    reg  c_estado_subd;
    reg  c_estado_desb;
    wire [6:0] c_estado_ocupacion;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [6:0] f_iq_ocupacion;
    wire f_iq_desborde;
    wire [6:0] f_d_ocupacion;
    wire f_d_subdesborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_subd = f_d_subdesborde;
    wire ps_c_estado_desb = f_iq_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_estado_subd <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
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
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = {17'd0, c_estado_ocupacion, 6'd0, c_estado_desb, c_estado_subd};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_iq_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada d
    wire [7:0] g_d_dout;
    wire g_d_llena, g_d_vacia;
    mod_qpsk_fifo #(.W(8), .AW(6)) fifo_d (
        .clk(clk), .rst(rst), .push(s_d_valid & s_d_ready), .din({s_d_data}), .full(g_d_llena),
        .pop(n_pide), .dout(g_d_dout), .empty(g_d_vacia), .count(f_d_ocupacion));
    assign f_d_subdesborde = n_pide & g_d_vacia;
    assign s_d_ready = ~g_d_llena;
    assign n_d = g_d_dout[1:0];
    // ---- flujo de salida iq
    wire [31:0] e_iq = {n_q, n_i};
    wire [31:0] d_iq = e_iq;
    wire [31:0] f_iq_din = {d_iq};
    wire [31:0] f_iq_dout;
    wire f_iq_llena, f_iq_vacia;
    assign f_iq_desborde = n_iq_val & f_iq_llena;
    mod_qpsk_fifo #(.W(32), .AW(6)) fifo_iq (
        .clk(clk), .rst(rst_nucleo), .push(n_iq_val), .din(f_iq_din), .full(f_iq_llena),
        .pop(m_iq_ready), .dout(f_iq_dout), .empty(f_iq_vacia), .count(f_iq_ocupacion));
    assign m_iq_valid = ~f_iq_vacia;
    assign m_iq_data = f_iq_dout[31:0];

    mod_qpsk #(.L(L)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .d(n_d),
        .pide(n_pide),
        .i(n_i),
        .q(n_q),
        .iq_val(n_iq_val)
    );
endmodule
