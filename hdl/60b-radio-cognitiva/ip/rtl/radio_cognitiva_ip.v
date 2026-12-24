// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 60b-radio-cognitiva: la IP «Radio cognitiva» sin bus: registros, flujos e interrupción alrededor del
// núcleo radio_cognitiva. Los envoltorios radio_cognitiva_axi, radio_cognitiva_avalon y radio_cognitiva_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module radio_cognitiva_ip (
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
    output wire          m_ocu_valid,
    input  wire          m_ocu_ready,
    output wire [15:0]   m_ocu_data,
    output wire          m_cls_valid,
    input  wire          m_cls_ready,
    output wire [127:0]  m_cls_data,
    output wire          irq,
    input  wire [11:0]   x
);
    localparam C = 15;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_barre;
    wire [11:0] n_x;
    wire n_ocu_val;
    wire [14:0] n_ocu_mask;
    wire n_cls_val;
    wire [3:0] n_cls_canal;
    wire [3:0] n_cls_clase;
    wire [31:0] n_cls_punt;
    wire [23:0] n_cls_t;
    wire [63:0] n_cls_rasgos;
    wire n_fin;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h60B00100;
    reg  c_ctrl_barre;
    reg  c_ctrl_irq_en;
    reg  c_estado_fin;
    reg  c_estado_desb_ocu;
    reg  c_estado_desb_cls;
    wire rst_nucleo = rst;
    wire [2:0] f_ocu_ocupacion;
    wire f_ocu_desborde;
    wire [4:0] f_cls_ocupacion;
    wire f_cls_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_fin = n_fin;
    wire ps_c_estado_desb_ocu = f_ocu_desborde;
    wire ps_c_estado_desb_cls = f_cls_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_barre <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_fin <= 1'd0;
            c_estado_desb_ocu <= 1'd0;
            c_estado_desb_cls <= 1'd0;
        end else begin
            c_ctrl_barre <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_barre <= wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_fin <= (c_estado_fin & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_fin;
            c_estado_desb_ocu <= (c_estado_desb_ocu & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb_ocu;
            c_estado_desb_cls <= (c_estado_desb_cls & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb_cls;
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
            2'd1: rd_data = {30'd0, c_ctrl_irq_en, 1'd0};   // CTRL
            2'd2: rd_data = {29'd0, c_estado_desb_cls, c_estado_desb_ocu, c_estado_fin};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_barre = c_ctrl_barre;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida ocu
    wire [14:0] e_ocu = n_ocu_mask;
    wire [15:0] d_ocu = e_ocu;
    wire [15:0] f_ocu_din = {d_ocu};
    wire [15:0] f_ocu_dout;
    wire f_ocu_llena, f_ocu_vacia;
    assign f_ocu_desborde = n_ocu_val & f_ocu_llena;
    radio_cognitiva_fifo #(.W(16), .AW(2)) fifo_ocu (
        .clk(clk), .rst(rst_nucleo), .push(n_ocu_val), .din(f_ocu_din), .full(f_ocu_llena),
        .pop(m_ocu_ready), .dout(f_ocu_dout), .empty(f_ocu_vacia), .count(f_ocu_ocupacion));
    assign m_ocu_valid = ~f_ocu_vacia;
    assign m_ocu_data = f_ocu_dout[15:0];
    // ---- flujo de salida cls
    wire [127:0] e_cls = {n_cls_rasgos, n_cls_t, n_cls_punt, n_cls_clase, n_cls_canal};
    wire [127:0] d_cls = e_cls;
    wire [127:0] f_cls_din = {d_cls};
    wire [127:0] f_cls_dout;
    wire f_cls_llena, f_cls_vacia;
    assign f_cls_desborde = n_cls_val & f_cls_llena;
    radio_cognitiva_fifo #(.W(128), .AW(4)) fifo_cls (
        .clk(clk), .rst(rst_nucleo), .push(n_cls_val), .din(f_cls_din), .full(f_cls_llena),
        .pop(m_cls_ready), .dout(f_cls_dout), .empty(f_cls_vacia), .count(f_cls_ocupacion));
    assign m_cls_valid = ~f_cls_vacia;
    assign m_cls_data = f_cls_dout[127:0];
    assign irq = (c_estado_fin & c_ctrl_irq_en) | (c_estado_desb_ocu & c_ctrl_irq_en) | (c_estado_desb_cls & c_ctrl_irq_en);
    assign n_x = x;

    radio_cognitiva #(.C(C)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .barre(n_barre),
        .x(n_x),
        .ocu_val(n_ocu_val),
        .ocu_mask(n_ocu_mask),
        .cls_val(n_cls_val),
        .cls_canal(n_cls_canal),
        .cls_clase(n_cls_clase),
        .cls_punt(n_cls_punt),
        .cls_t(n_cls_t),
        .cls_rasgos(n_cls_rasgos),
        .fin(n_fin)
    );
endmodule
