// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 45b-fm: la IP «Discriminador de FM por arcotangente» sin bus: registros, flujos e interrupción alrededor del
// núcleo fm_discriminador. Los envoltorios fm_discriminador_axi, fm_discriminador_avalon y fm_discriminador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module fm_discriminador_ip (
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
    input  wire          s_iq_valid,
    output wire          s_iq_ready,
    input  wire [31:0]   s_iq_data,
    output wire          m_a_valid,
    input  wire          m_a_ready,
    output wire [31:0]   m_a_data,
    output wire [17:0]   m_a_user
);
    localparam W = 16;
    localparam F = 8;
    localparam ALFA = 5240;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_i_ent;
    wire [15:0] n_q_ent;
    wire n_val_sal;
    wire [15:0] n_frec;
    wire [15:0] n_audio;
    wire [17:0] n_modulo;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h45B00100;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_a_ocupacion;
    wire f_a_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_a_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd1) ? wm[8] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_a_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada iq
    assign s_iq_ready = credito_iq;
    assign n_val_ent = s_iq_valid & s_iq_ready;
    assign n_i_ent = s_iq_data[15:0];
    assign n_q_ent = s_iq_data[31:16];
    // ---- flujo de salida a
    wire [31:0] e_a = {n_frec, n_audio};
    wire [31:0] d_a = e_a;
    wire [49:0] f_a_din = {n_modulo, d_a};
    wire [49:0] f_a_dout;
    wire f_a_llena, f_a_vacia;
    assign f_a_desborde = n_val_sal & f_a_llena;
    fm_discriminador_fifo #(.W(50), .AW(4)) fifo_a (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_a_din), .full(f_a_llena),
        .pop(m_a_ready), .dout(f_a_dout), .empty(f_a_vacia), .count(f_a_ocupacion));
    assign m_a_valid = ~f_a_vacia;
    assign m_a_data = f_a_dout[31:0];
    assign m_a_user = f_a_dout[50-1:32];
    // crédito: cada palabra aceptada en iq saldrá por a; en camino + en el FIFO < 16
    reg  [5:0] vuelo_a;
    assign credito_iq = ({1'b0, f_a_ocupacion} + vuelo_a) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_a <= 6'd0;
        else vuelo_a <= vuelo_a + (s_iq_valid & s_iq_ready) - n_val_sal;

    fm_discriminador #(.W(W), .F(F), .ALFA(ALFA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .i_ent(n_i_ent),
        .q_ent(n_q_ent),
        .val_sal(n_val_sal),
        .frec(n_frec),
        .audio(n_audio),
        .modulo(n_modulo)
    );
endmodule
