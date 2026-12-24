// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 46b-demod-qpsk: la IP «Demodulador QPSK con filtro adaptado» sin bus: registros, flujos e interrupción alrededor del
// núcleo demod_qpsk. Los envoltorios demod_qpsk_axi, demod_qpsk_avalon y demod_qpsk_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module demod_qpsk_ip (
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
    output wire          m_z_valid,
    input  wire          m_z_ready,
    output wire [31:0]   m_z_data,
    output wire [1:0]    m_z_user
);
    localparam L = 4;
    localparam FASE = 0;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_i;
    wire [15:0] n_q;
    wire n_iq_val;
    wire [15:0] n_zi;
    wire [15:0] n_zq;
    wire [1:0] n_d;
    wire n_d_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h46B00100;
    localparam [7:0] c_muestras_valor = L;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_z_ocupacion;
    wire f_z_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_z_desborde;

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
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[8] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {24'd0, c_muestras_valor};   // MUESTRAS
            2'd2: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_z_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada iq
    assign s_iq_ready = credito_iq;
    assign n_iq_val = s_iq_valid & s_iq_ready;
    assign n_i = s_iq_data[15:0];
    assign n_q = s_iq_data[31:16];
    // ---- flujo de salida z
    wire [31:0] e_z = {n_zq, n_zi};
    wire [31:0] d_z = e_z;
    wire [33:0] f_z_din = {n_d, d_z};
    wire [33:0] f_z_dout;
    wire f_z_llena, f_z_vacia;
    assign f_z_desborde = n_d_val & f_z_llena;
    demod_qpsk_fifo #(.W(34), .AW(4)) fifo_z (
        .clk(clk), .rst(rst_nucleo), .push(n_d_val), .din(f_z_din), .full(f_z_llena),
        .pop(m_z_ready), .dout(f_z_dout), .empty(f_z_vacia), .count(f_z_ocupacion));
    assign m_z_valid = ~f_z_vacia;
    assign m_z_data = f_z_dout[31:0];
    assign m_z_user = f_z_dout[34-1:32];
    // crédito: cada 4 palabras aceptadas en iq dan 1 en z; en camino + en el FIFO + las que da la siguiente ≤ 16
    reg  [5:0] vuelo_z;
    reg  [3:0] fase_z;
    wire [4:0] suma_z = fase_z + 5'd1;
    wire [4:0] k_z = suma_z / 5'd4;
    wire entra_z = s_iq_valid & s_iq_ready;
    assign credito_iq = ({1'b0, f_z_ocupacion} + vuelo_z + 6'd1) <= 6'd16;
    always @(posedge clk)
        if (rst_nucleo) begin
            vuelo_z <= 6'd0;
            fase_z <= 4'd0;
        end else begin
            vuelo_z <= vuelo_z + (entra_z ? k_z : 5'd0) - n_d_val;
            if (entra_z) fase_z <= suma_z - k_z * 5'd4;
        end

    demod_qpsk #(.L(L), .FASE(FASE)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .i(n_i),
        .q(n_q),
        .iq_val(n_iq_val),
        .zi(n_zi),
        .zq(n_zq),
        .d(n_d),
        .d_val(n_d_val)
    );
endmodule
