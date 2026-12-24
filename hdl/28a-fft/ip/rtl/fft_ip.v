// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 28a-fft: la IP «FFT radix-2 en flujo de 256 puntos» sin bus: registros, flujos e interrupción alrededor del
// núcleo fft. Los envoltorios fft_axi, fft_avalon y fft_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module fft_ip #(
    parameter INVERSA = 0
) (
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
    input  wire [31:0]   s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [31:0]   m_y_data,
    output wire          m_y_last,
    output wire [7:0]    m_y_user
);
    localparam N = 256;
    localparam W = 16;
    localparam ESCALA = -1;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [15:0] n_ent_re;
    wire [15:0] n_ent_im;
    wire n_sal_val;
    wire n_sal_ini;
    wire [7:0] n_sal_k;
    wire [15:0] n_sal_re;
    wire [15:0] n_sal_im;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h28A00100;
    localparam [15:0] c_puntos_valor = N;
    wire [10:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [10:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            2'd1: rd_data = {16'd0, c_puntos_valor};   // PUNTOS
            2'd2: rd_data = {21'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_ent_val = s_x_valid & s_x_ready;
    assign n_ent_re = s_x_data[15:0];
    assign n_ent_im = s_x_data[31:16];
    // ---- flujo de salida y
    wire [31:0] e_y = {n_sal_im, n_sal_re};
    wire [31:0] d_y = e_y;
    // tlast cada N palabras, contadas desde el reset
    reg [31:0] cuenta_y;
    wire ult_y = (cuenta_y == (N) - 1);
    always @(posedge clk)
        if (rst_nucleo) cuenta_y <= 32'd0;
        else if (n_sal_val) cuenta_y <= ult_y ? 32'd0 : cuenta_y + 32'd1;
    wire [40:0] f_y_din = {ult_y, n_sal_k, d_y};
    wire [40:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_sal_val & f_y_llena;
    fft_fifo #(.W(41), .AW(10)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_sal_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[31:0];
    assign m_y_user = f_y_dout[40-1:32];
    assign m_y_last = f_y_dout[40];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 1024
    reg  [11:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 12'd1024;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 12'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_sal_val;

    fft #(.N(N), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_re(n_ent_re),
        .ent_im(n_ent_im),
        .sal_val(n_sal_val),
        .sal_ini(n_sal_ini),
        .sal_k(n_sal_k),
        .sal_re(n_sal_re),
        .sal_im(n_sal_im)
    );
endmodule
