// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33f-morfologia: la IP «Umbral y morfología 3 × 3» sin bus: registros, flujos e interrupción alrededor del
// núcleo morfologia. Los envoltorios morfologia_axi, morfologia_avalon y morfologia_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module morfologia_ip (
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
    output wire          m_y_user
);
    localparam ANCHO = 640;
    localparam BPP = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_e;
    wire n_sof_e;
    wire [7:0] n_pix_e;
    wire [7:0] n_umbral;
    wire [1:0] n_modo;
    wire n_val_s;
    wire n_sof_s;
    wire [7:0] n_pix_s;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h33F00100;
    localparam [11:0] c_ancho_valor = ANCHO;
    reg  [1:0] c_ctrl_modo;
    reg  [7:0] c_umbral_valor;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_modo <= 2'd0;
            c_umbral_valor <= 8'd128;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd2: begin   // CTRL
                        c_ctrl_modo <= (c_ctrl_modo & ~m[1:0]) | wm[1:0];
                    end
                    3'd3: begin   // UMBRAL
                        c_umbral_valor <= (c_umbral_valor & ~m[7:0]) | wm[7:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            3'd1: rd_data = {20'd0, c_ancho_valor};   // ANCHO
            3'd2: rd_data = {30'd0, c_ctrl_modo};   // CTRL
            3'd3: rd_data = {24'd0, c_umbral_valor};   // UMBRAL
            3'd4: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_modo = c_ctrl_modo;
    assign n_umbral = c_umbral_valor;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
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
    morfologia_fifo #(.W(9), .AW(4)) fifo_y (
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

    morfologia #(.ANCHO(ANCHO), .BPP(BPP)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_e(n_val_e),
        .sof_e(n_sof_e),
        .pix_e(n_pix_e),
        .umbral(n_umbral),
        .modo(n_modo),
        .val_s(n_val_s),
        .sof_s(n_sof_s),
        .pix_s(n_pix_s)
    );
endmodule
