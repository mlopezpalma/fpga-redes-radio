// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 03b-sincronizador: la IP «Puente de sincronización entre dos relojes» sin bus: registros, flujos e interrupción alrededor del
// núcleo sincronizador. Los envoltorios sincronizador_axi, sincronizador_avalon y sincronizador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module sincronizador_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          clk_clk_b,
    input  wire          rst_clk_b,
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
    output wire [7:0]    m_y_data,
    output wire          nivel_b,
    output wire          pulso_b
);
    localparam N = 2;
    localparam D = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_nivel_a;
    wire n_pulso_a;
    wire n_envia_a;
    wire [7:0] n_dato_a;
    wire n_ocupado_a;
    wire n_rst_b;
    wire n_nivel_b;
    wire n_pulso_b;
    wire [7:0] n_dato_b;
    wire n_valido_b;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h3B00100;
    reg  c_ctrl_nivel;
    reg  c_ctrl_pulso;
    wire c_estado_ocupado;
    wire c_estado_nivel_b;
    localparam [3:0] c_forma_n = N;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_nivel <= 1'd0;
            c_ctrl_pulso <= 1'd0;
        end else begin
            c_ctrl_pulso <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_nivel <= (c_ctrl_nivel & ~m[0]) | wm[0];
                        c_ctrl_pulso <= wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            2'd1: rd_data = {30'd0, 1'd0, c_ctrl_nivel};   // CTRL
            2'd2: rd_data = {30'd0, c_estado_nivel_b, c_estado_ocupado};   // ESTADO
            2'd3: rd_data = {28'd0, c_forma_n};   // FORMA
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_nivel_a = c_ctrl_nivel;
    assign n_pulso_a = c_ctrl_pulso;
    assign c_estado_ocupado = n_ocupado_a;
    reg s1_c_estado_nivel_b, s2_c_estado_nivel_b;
    always @(posedge clk) begin s1_c_estado_nivel_b <= n_nivel_b; s2_c_estado_nivel_b <= s1_c_estado_nivel_b; end
    assign c_estado_nivel_b = s2_c_estado_nivel_b;
    assign n_rst = rst_nucleo;
    assign n_rst_b = rst_clk_b;
    // ---- flujo de entrada x
    assign s_x_ready = (~n_ocupado_a);
    assign n_envia_a = s_x_valid & s_x_ready;
    assign n_dato_a = s_x_data[7:0];
    // ---- flujo de salida y (reloj clk_b)
    wire [7:0] e_y = n_dato_b;
    wire [7:0] d_y = e_y;
    wire [7:0] f_y_din = {d_y};
    wire [7:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_valido_b & f_y_llena;
    sincronizador_fifo #(.W(8), .AW(4)) fifo_y (
        .clk(clk_clk_b), .rst(rst_clk_b), .push(n_valido_b), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[7:0];
    assign nivel_b = n_nivel_b;
    assign pulso_b = n_pulso_b;

    sincronizador #(.N(N), .D(D)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .nivel_a(n_nivel_a),
        .pulso_a(n_pulso_a),
        .envia_a(n_envia_a),
        .dato_a(n_dato_a),
        .ocupado_a(n_ocupado_a),
        .clk_b(clk_clk_b),
        .rst_b(n_rst_b),
        .nivel_b(n_nivel_b),
        .pulso_b(n_pulso_b),
        .dato_b(n_dato_b),
        .valido_b(n_valido_b)
    );
endmodule
