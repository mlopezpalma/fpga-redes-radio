// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 17a-media-exp: la IP «Media exponencial con signo» sin bus: registros, flujos e interrupción alrededor del
// núcleo media_exp. Los envoltorios media_exp_axi, media_exp_avalon y media_exp_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module media_exp_ip (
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
    input  wire [15:0]   s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          m_y_last
);
    localparam W = 16;
    localparam K = 4;
    localparam G = 4;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_x;
    wire n_x_val;
    wire [15:0] n_y;
    wire n_y_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h17A00100;
    reg  c_ctrl_en;
    localparam [7:0] c_k_valor = K;
    wire [4:0] c_ocupacion_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd1;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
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
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = {24'd0, c_k_valor};   // K
            2'd3: rd_data = {27'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_ocupacion_valor = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_x_val = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    // tlast cada 256 palabras, contadas desde el reset
    reg [31:0] cuenta_y;
    wire ult_y = (cuenta_y == (256) - 1);
    always @(posedge clk)
        if (rst_nucleo) cuenta_y <= 32'd0;
        else if (n_y_val) cuenta_y <= ult_y ? 32'd0 : cuenta_y + 32'd1;
    wire [16:0] f_y_din = {ult_y, d_y};
    wire [16:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_y_val & f_y_llena;
    media_exp_fifo #(.W(17), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_y_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    assign m_y_last = f_y_dout[16];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_y_val;

    media_exp #(.W(W), .K(K), .G(G)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .x_val(n_x_val),
        .y(n_y),
        .y_val(n_y_val)
    );
endmodule
