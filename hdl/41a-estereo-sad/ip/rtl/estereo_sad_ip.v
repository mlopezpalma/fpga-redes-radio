// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 41a-estereo-sad: la IP «Estéreo por SAD de 3 × 3 y 16 disparidades» sin bus: registros, flujos e interrupción alrededor del
// núcleo estereo_sad. Los envoltorios estereo_sad_axi, estereo_sad_avalon y estereo_sad_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module estereo_sad_ip (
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
    input  wire          s_par_valid,
    output wire          s_par_ready,
    input  wire [15:0]   s_par_data,
    input  wire          s_par_user,
    output wire          m_disp_valid,
    input  wire          m_disp_ready,
    output wire [15:0]   m_disp_data,
    output wire          m_disp_last,
    output wire [1:0]    m_disp_user
);
    localparam ANCHO = 160;
    localparam BPP = 8;
    localparam D = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_e;
    wire n_sof_e;
    wire [7:0] n_izq_e;
    wire [7:0] n_der_e;
    wire n_val_s;
    wire n_sof_s;
    wire n_dentro_s;
    wire [3:0] n_disp_s;
    wire [11:0] n_sad_s;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h41A00100;
    localparam [31:0] c_geometria_valor = ANCHO + (D << 16);
    wire [5:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [5:0] f_disp_ocupacion;
    wire f_disp_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_disp_desborde;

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
            2'd1: rd_data = c_geometria_valor;   // GEOMETRIA
            2'd2: rd_data = {23'd0, c_estado_desb, 2'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_disp_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada par
    assign s_par_ready = credito_par;
    assign n_val_e = s_par_valid & s_par_ready;
    assign n_izq_e = s_par_data[7:0];
    assign n_der_e = s_par_data[15:8];
    assign n_sof_e = s_par_user;
    // ---- flujo de salida disp
    wire [15:0] e_disp = {n_sad_s, n_disp_s};
    wire [15:0] d_disp = e_disp;
    // tlast cada ANCHO palabras, contadas desde el reset
    reg [31:0] cuenta_disp;
    wire ult_disp = (cuenta_disp == (ANCHO) - 1);
    always @(posedge clk)
        if (rst_nucleo) cuenta_disp <= 32'd0;
        else if (n_val_s) cuenta_disp <= ult_disp ? 32'd0 : cuenta_disp + 32'd1;
    wire [18:0] f_disp_din = {ult_disp, {n_dentro_s, n_sof_s}, d_disp};
    wire [18:0] f_disp_dout;
    wire f_disp_llena, f_disp_vacia;
    assign f_disp_desborde = n_val_s & f_disp_llena;
    estereo_sad_fifo #(.W(19), .AW(5)) fifo_disp (
        .clk(clk), .rst(rst_nucleo), .push(n_val_s), .din(f_disp_din), .full(f_disp_llena),
        .pop(m_disp_ready), .dout(f_disp_dout), .empty(f_disp_vacia), .count(f_disp_ocupacion));
    assign m_disp_valid = ~f_disp_vacia;
    assign m_disp_data = f_disp_dout[15:0];
    assign m_disp_user = f_disp_dout[18-1:16];
    assign m_disp_last = f_disp_dout[18];
    // crédito: cada palabra aceptada en par saldrá por disp; en camino + en el FIFO < 32
    reg  [6:0] vuelo_disp;
    assign credito_par = ({1'b0, f_disp_ocupacion} + vuelo_disp) < 7'd32;
    always @(posedge clk)
        if (rst_nucleo) vuelo_disp <= 7'd0;
        else vuelo_disp <= vuelo_disp + (s_par_valid & s_par_ready) - n_val_s;

    estereo_sad #(.ANCHO(ANCHO), .BPP(BPP), .D(D)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_e(n_val_e),
        .sof_e(n_sof_e),
        .izq_e(n_izq_e),
        .der_e(n_der_e),
        .val_s(n_val_s),
        .sof_s(n_sof_s),
        .dentro_s(n_dentro_s),
        .disp_s(n_disp_s),
        .sad_s(n_sad_s)
    );
endmodule
