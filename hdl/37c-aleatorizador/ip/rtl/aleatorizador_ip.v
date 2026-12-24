// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 37c-aleatorizador: la IP «Aleatorizador x^7 + x^4 + 1» sin bus: registros, flujos e interrupción alrededor del
// núcleo aleatorizador. Los envoltorios aleatorizador_axi, aleatorizador_avalon y aleatorizador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module aleatorizador_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [7:0]    s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [7:0]    m_y_data
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_carga;
    wire [6:0] n_semilla;
    wire n_autosinc;
    wire n_deshacer;
    wire n_x_val;
    wire n_x;
    wire n_y;
    wire n_y_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h37C00100;
    reg  c_ctrl_autosinc;
    reg  c_ctrl_deshacer;
    reg  c_ctrl_carga;
    reg  [6:0] c_semilla_valor;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_y_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_autosinc <= 1'd0;
            c_ctrl_deshacer <= 1'd0;
            c_ctrl_carga <= 1'd0;
            c_semilla_valor <= 7'd127;
            c_estado_desb <= 1'd0;
        end else begin
            c_ctrl_carga <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_autosinc <= (c_ctrl_autosinc & ~m[0]) | wm[0];
                        c_ctrl_deshacer <= (c_ctrl_deshacer & ~m[1]) | wm[1];
                        c_ctrl_carga <= wm[2];
                    end
                    2'd2: begin   // SEMILLA
                        c_semilla_valor <= (c_semilla_valor & ~m[6:0]) | wm[6:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd3) ? wm[8] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {29'd0, 1'd0, c_ctrl_deshacer, c_ctrl_autosinc};   // CTRL
            2'd2: rd_data = {25'd0, c_semilla_valor};   // SEMILLA
            2'd3: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_autosinc = c_ctrl_autosinc;
    assign n_deshacer = c_ctrl_deshacer;
    assign n_carga = c_ctrl_carga;
    assign n_semilla = c_semilla_valor;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = (~n_carga) & credito_x;
    assign n_x_val = s_x_valid & s_x_ready;
    assign n_x = s_x_data[0];
    // ---- flujo de salida y
    wire e_y = n_y;
    wire [7:0] d_y = e_y;
    wire [7:0] f_y_din = {d_y};
    wire [7:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_y_val & f_y_llena;
    aleatorizador_fifo #(.W(8), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_y_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[7:0];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_y_val;

    aleatorizador nucleo (
        .clk(clk),
        .rst(n_rst),
        .carga(n_carga),
        .semilla(n_semilla),
        .autosinc(n_autosinc),
        .deshacer(n_deshacer),
        .x_val(n_x_val),
        .x(n_x),
        .y(n_y),
        .y_val(n_y_val)
    );
endmodule
