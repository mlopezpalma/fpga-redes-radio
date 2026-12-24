// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 49a-lvds-iq: la IP «Desentramado LVDS del AD9361» sin bus: registros, flujos e interrupción alrededor del
// núcleo lvds_iq. Los envoltorios lvds_iq_axi, lvds_iq_avalon y lvds_iq_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module lvds_iq_ip (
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
    output wire          m_iq_valid,
    input  wire          m_iq_ready,
    output wire [47:0]   m_iq_data,
    output wire          irq,
    input  wire [5:0]    d_r,
    input  wire [5:0]    d_f,
    input  wire          fr_r,
    input  wire          fr_f
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_modo2r;
    wire [5:0] n_d_r;
    wire [5:0] n_d_f;
    wire n_fr_r;
    wire n_fr_f;
    wire [11:0] n_i0;
    wire [11:0] n_q0;
    wire [11:0] n_i1;
    wire [11:0] n_q1;
    wire n_val;
    wire n_err;
    wire n_eng;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h49A00100;
    reg  c_ctrl_modo2r;
    reg  c_ctrl_irq_en;
    wire c_estado_eng;
    reg  c_estado_err;
    reg  c_estado_desb;
    wire [4:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [4:0] f_iq_ocupacion;
    wire f_iq_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_err = n_err;
    wire ps_c_estado_desb = f_iq_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_modo2r <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_err <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_modo2r <= (c_ctrl_modo2r & ~m[0]) | wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_err <= (c_estado_err & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_err;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2, 2'd3: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_modo2r};   // CTRL
            2'd2: rd_data = {29'd0, c_estado_desb, c_estado_err, c_estado_eng};   // ESTADO
            2'd3: rd_data = {27'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_modo2r = c_ctrl_modo2r;
    assign c_estado_eng = n_eng;
    assign c_ocupacion_valor = f_iq_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida iq
    wire [47:0] e_iq = {n_q1, n_i1, n_q0, n_i0};
    wire [47:0] d_iq = e_iq;
    wire [47:0] f_iq_din = {d_iq};
    wire [47:0] f_iq_dout;
    wire f_iq_llena, f_iq_vacia;
    assign f_iq_desborde = n_val & f_iq_llena;
    lvds_iq_fifo #(.W(48), .AW(4)) fifo_iq (
        .clk(clk), .rst(rst_nucleo), .push(n_val), .din(f_iq_din), .full(f_iq_llena),
        .pop(m_iq_ready), .dout(f_iq_dout), .empty(f_iq_vacia), .count(f_iq_ocupacion));
    assign m_iq_valid = ~f_iq_vacia;
    assign m_iq_data = f_iq_dout[47:0];
    assign irq = (c_estado_err & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);
    assign n_d_r = d_r;
    assign n_d_f = d_f;
    assign n_fr_r = fr_r;
    assign n_fr_f = fr_f;

    lvds_iq nucleo (
        .clk(clk),
        .rst(n_rst),
        .modo2r(n_modo2r),
        .d_r(n_d_r),
        .d_f(n_d_f),
        .fr_r(n_fr_r),
        .fr_f(n_fr_f),
        .i0(n_i0),
        .q0(n_q0),
        .i1(n_i1),
        .q1(n_q1),
        .val(n_val),
        .err(n_err),
        .eng(n_eng)
    );
endmodule
