// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 37b-viterbi: la IP «Decodificador de Viterbi K = 7» sin bus: registros, flujos e interrupción alrededor del
// núcleo viterbi. Los envoltorios viterbi_axi, viterbi_avalon y viterbi_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module viterbi_ip (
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
    input  wire          s_sim_valid,
    output wire          s_sim_ready,
    input  wire [7:0]    s_sim_data,
    output wire          m_bits_valid,
    input  wire          m_bits_ready,
    output wire [15:0]   m_bits_data
);
    localparam K = 7;
    localparam Q = 3;
    localparam W = 9;
    localparam A = 9;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_inicio;
    wire n_val_ent;
    wire [2:0] n_r0;
    wire [2:0] n_r1;
    wire n_fin;
    wire n_val_sal;
    wire n_bit_sal;
    wire [8:0] n_pos_sal;
    wire n_ocupado;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h37B00100;
    reg  c_ctrl_inicio;
    reg  c_ctrl_fin;
    wire c_estado_ocupado;
    reg  c_estado_desb;
    wire [9:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [9:0] f_bits_ocupacion;
    wire f_bits_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_bits_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_inicio <= 1'd0;
            c_ctrl_fin <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            c_ctrl_inicio <= 1'd0;
            c_ctrl_fin <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_inicio <= wm[0];
                        c_ctrl_fin <= wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            2'd1: rd_data = {30'd0, 1'd0, 1'd0};   // CTRL
            2'd2: rd_data = {14'd0, c_estado_ocupacion, 6'd0, c_estado_desb, c_estado_ocupado};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_inicio = c_ctrl_inicio;
    assign n_fin = c_ctrl_fin;
    assign c_estado_ocupado = n_ocupado;
    assign c_estado_ocupacion = f_bits_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada sim
    assign s_sim_ready = (~n_inicio & ~n_fin);
    assign n_val_ent = s_sim_valid & s_sim_ready;
    assign n_r0 = s_sim_data[2:0];
    assign n_r1 = s_sim_data[5:3];
    // ---- flujo de salida bits
    wire [9:0] e_bits = {n_pos_sal, n_bit_sal};
    wire [15:0] d_bits = e_bits;
    wire [15:0] f_bits_din = {d_bits};
    wire [15:0] f_bits_dout;
    wire f_bits_llena, f_bits_vacia;
    assign f_bits_desborde = n_val_sal & f_bits_llena;
    viterbi_fifo #(.W(16), .AW(9)) fifo_bits (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_bits_din), .full(f_bits_llena),
        .pop(m_bits_ready), .dout(f_bits_dout), .empty(f_bits_vacia), .count(f_bits_ocupacion));
    assign m_bits_valid = ~f_bits_vacia;
    assign m_bits_data = f_bits_dout[15:0];

    viterbi #(.K(K), .Q(Q), .W(W), .A(A)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .inicio(n_inicio),
        .val_ent(n_val_ent),
        .r0(n_r0),
        .r1(n_r1),
        .fin(n_fin),
        .val_sal(n_val_sal),
        .bit_sal(n_bit_sal),
        .pos_sal(n_pos_sal),
        .ocupado(n_ocupado)
    );
endmodule
