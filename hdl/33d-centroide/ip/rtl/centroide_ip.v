// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33d-centroide: la IP «Umbral, momentos y caja de un objeto» sin bus: registros, flujos e interrupción alrededor del
// núcleo centroide. Los envoltorios centroide_axi, centroide_avalon y centroide_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module centroide_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [2:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [2:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [7:0]    s_x_data,
    input  wire          s_x_user,
    output wire          m_res_valid,
    input  wire          m_res_ready,
    output wire [119:0]  m_res_data,
    output wire          irq
);
    localparam ANCHO = 640;
    localparam ALTO = 480;
    localparam BPP = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_e;
    wire n_sof_e;
    wire [7:0] n_pix_e;
    wire [7:0] n_umbral;
    wire n_listo;
    wire [18:0] n_n;
    wire [27:0] n_sx;
    wire [27:0] n_sy;
    wire [9:0] n_xmin;
    wire [9:0] n_xmax;
    wire [8:0] n_ymin;
    wire [8:0] n_ymax;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h33D00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_imagen;
    reg  c_estado_desb;
    reg  [7:0] c_umbral_valor;
    localparam [11:0] c_tamano_ancho = ANCHO;
    localparam [11:0] c_tamano_alto = ALTO;
    wire rst_nucleo = rst;
    wire [2:0] f_res_ocupacion;
    wire f_res_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_imagen = n_listo;
    wire ps_c_estado_desb = f_res_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_imagen <= 1'd0;
            c_estado_desb <= 1'd0;
            c_umbral_valor <= 8'd128;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    3'd3: begin   // UMBRAL
                        c_umbral_valor <= (c_umbral_valor & ~m[7:0]) | wm[7:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_imagen <= (c_estado_imagen & ~((wr_en && wr_idx == 3'd2) ? wm[0] : 1'd0)) | ps_c_estado_imagen;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd2: rd_data = {30'd0, c_estado_desb, c_estado_imagen};   // ESTADO
            3'd3: rd_data = {24'd0, c_umbral_valor};   // UMBRAL
            3'd4: rd_data = {4'd0, c_tamano_alto, 4'd0, c_tamano_ancho};   // TAMANO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_umbral = c_umbral_valor;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_val_e = s_x_valid & s_x_ready;
    assign n_pix_e = s_x_data[7:0];
    assign n_sof_e = s_x_user;
    // ---- flujo de salida res
    wire [112:0] e_res = {n_ymax, n_ymin, n_xmax, n_xmin, n_sy, n_sx, n_n};
    wire [119:0] d_res = e_res;
    wire [119:0] f_res_din = {d_res};
    wire [119:0] f_res_dout;
    wire f_res_llena, f_res_vacia;
    assign f_res_desborde = n_listo & f_res_llena;
    centroide_fifo #(.W(120), .AW(2)) fifo_res (
        .clk(clk), .rst(rst_nucleo), .push(n_listo), .din(f_res_din), .full(f_res_llena),
        .pop(m_res_ready), .dout(f_res_dout), .empty(f_res_vacia), .count(f_res_ocupacion));
    assign m_res_valid = ~f_res_vacia;
    assign m_res_data = f_res_dout[119:0];
    assign irq = (c_estado_imagen & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    centroide #(.ANCHO(ANCHO), .ALTO(ALTO), .BPP(BPP)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_e(n_val_e),
        .sof_e(n_sof_e),
        .pix_e(n_pix_e),
        .umbral(n_umbral),
        .listo(n_listo),
        .n(n_n),
        .sx(n_sx),
        .sy(n_sy),
        .xmin(n_xmin),
        .xmax(n_xmax),
        .ymin(n_ymin),
        .ymax(n_ymax)
    );
endmodule
