// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33g-ecualizacion: la IP «Ecualización de histograma y tabla gamma» sin bus: registros, flujos e interrupción alrededor del
// núcleo ecualizacion. Los envoltorios ecualizacion_axi, ecualizacion_avalon y ecualizacion_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module ecualizacion_ip #(
    parameter ANCHO = 640,
    parameter ALTO = 480
) (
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
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [7:0]    m_y_data,
    output wire          m_y_user,
    output wire          irq
);
    localparam S = 24;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_e;
    wire n_sof_e;
    wire [7:0] n_pix_e;
    wire n_listo_e;
    wire n_modo;
    wire n_tabla_we;
    wire [7:0] n_tabla_dir;
    wire [7:0] n_tabla_dato;
    wire n_val_s;
    wire n_sof_s;
    wire [7:0] n_pix_s;
    wire n_fin;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h33100100;
    reg  c_ctrl_modo;
    reg  c_ctrl_irq_en;
    reg  c_estado_imagen;
    wire c_estado_listo;
    wire [4:0] c_estado_ocupacion;
    reg  [7:0] c_tabla_dir;
    reg  [7:0] c_tabla_dato;
    reg  c_tabla_esc;
    localparam [11:0] c_tamano_ancho = ANCHO;
    localparam [11:0] c_tamano_alto = ALTO;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_imagen = n_fin;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_modo <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_imagen <= 1'd0;
            c_tabla_dir <= 8'd0;
            c_tabla_dato <= 8'd0;
            c_tabla_esc <= 1'd0;
        end else begin
            c_tabla_esc <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_modo <= (c_ctrl_modo & ~m[0]) | wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    3'd3: begin   // TABLA
                        c_tabla_dir <= (c_tabla_dir & ~m[7:0]) | wm[7:0];
                        c_tabla_dato <= (c_tabla_dato & ~m[15:8]) | wm[15:8];
                        c_tabla_esc <= wm[16];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_imagen <= (c_estado_imagen & ~((wr_en && wr_idx == 3'd2) ? wm[0] : 1'd0)) | ps_c_estado_imagen;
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
            3'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_modo};   // CTRL
            3'd2: rd_data = {25'd0, c_estado_ocupacion, c_estado_listo, c_estado_imagen};   // ESTADO
            3'd3: rd_data = {15'd0, 1'd0, c_tabla_dato, c_tabla_dir};   // TABLA
            3'd4: rd_data = {4'd0, c_tamano_alto, 4'd0, c_tamano_ancho};   // TAMANO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_modo = c_ctrl_modo;
    assign c_estado_listo = n_listo_e;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_tabla_dir = c_tabla_dir;
    assign n_tabla_dato = c_tabla_dato;
    assign n_tabla_we = c_tabla_esc;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = (n_listo_e) & credito_x;
    assign n_val_e = s_x_valid & s_x_ready;
    assign n_pix_e = s_x_data[7:0];
    assign n_sof_e = s_x_user;
    // ---- flujo de salida y
    wire [7:0] e_y = n_pix_s;
    wire [7:0] d_y = e_y;
    wire [8:0] f_y_din = {n_sof_s, d_y};
    wire [8:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_s & f_y_llena;
    ecualizacion_fifo #(.W(9), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_s), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[7:0];
    assign m_y_user = f_y_dout[8];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_val_s;
    assign irq = (c_estado_imagen & c_ctrl_irq_en);

    ecualizacion #(.ANCHO(ANCHO), .ALTO(ALTO), .S(S)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_e(n_val_e),
        .sof_e(n_sof_e),
        .pix_e(n_pix_e),
        .listo_e(n_listo_e),
        .modo(n_modo),
        .tabla_we(n_tabla_we),
        .tabla_dir(n_tabla_dir),
        .tabla_dato(n_tabla_dato),
        .val_s(n_val_s),
        .sof_s(n_sof_s),
        .pix_s(n_pix_s),
        .fin(n_fin)
    );
endmodule
