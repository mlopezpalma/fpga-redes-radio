// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 48a-ofdm: la IP «Modulador OFDM de 64 subportadoras» sin bus: registros, flujos e interrupción alrededor del
// núcleo ofdm_tx. Los envoltorios ofdm_tx_axi, ofdm_tx_avalon y ofdm_tx_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module ofdm_tx_ip (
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
    input  wire          s_d_valid,
    output wire          s_d_ready,
    input  wire [7:0]    s_d_data,
    output wire          m_x_valid,
    input  wire          m_x_ready,
    output wire [31:0]   m_x_data,
    output wire          m_x_user
);
    localparam A = 16384;
    localparam AP = 23170;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [1:0] n_d;
    wire n_pide;
    wire n_sal_val;
    wire n_sal_ini;
    wire [15:0] n_sal_re;
    wire [15:0] n_sal_im;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h48A00100;
    reg  c_ctrl_en;
    reg  c_estado_subd;
    reg  c_estado_desb;
    wire [6:0] c_estado_ocupacion;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [6:0] f_x_ocupacion;
    wire f_x_desborde;
    wire [7:0] f_d_ocupacion;
    wire f_d_subdesborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_subd = f_d_subdesborde;
    wire ps_c_estado_desb = f_x_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_estado_subd <= 1'd0;
            c_estado_desb <= 1'd0;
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
            c_estado_subd <= (c_estado_subd & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_subd;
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
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = {17'd0, c_estado_ocupacion, 6'd0, c_estado_desb, c_estado_subd};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_x_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada d
    wire [7:0] g_d_dout;
    wire g_d_llena, g_d_vacia;
    ofdm_tx_fifo #(.W(8), .AW(7)) fifo_d (
        .clk(clk), .rst(rst), .push(s_d_valid & s_d_ready), .din({s_d_data}), .full(g_d_llena),
        .pop(n_pide), .dout(g_d_dout), .empty(g_d_vacia), .count(f_d_ocupacion));
    assign f_d_subdesborde = n_pide & g_d_vacia;
    assign s_d_ready = ~g_d_llena & credito_d;
    assign n_d = g_d_dout[1:0];
    // ---- flujo de salida x
    wire [31:0] e_x = {n_sal_im, n_sal_re};
    wire [31:0] d_x = e_x;
    wire [32:0] f_x_din = {n_sal_ini, d_x};
    wire [32:0] f_x_dout;
    wire f_x_llena, f_x_vacia;
    assign f_x_desborde = n_sal_val & f_x_llena;
    ofdm_tx_fifo #(.W(33), .AW(6)) fifo_x (
        .clk(clk), .rst(rst_nucleo), .push(n_sal_val), .din(f_x_din), .full(f_x_llena),
        .pop(m_x_ready), .dout(f_x_dout), .empty(f_x_vacia), .count(f_x_ocupacion));
    assign m_x_valid = ~f_x_vacia;
    assign m_x_data = f_x_dout[31:0];
    assign m_x_user = f_x_dout[32];
    // crédito: cada 48 palabras aceptadas en d dan 80 en x; en camino + en el FIFO + las que da la siguiente ≤ 64
    reg  [7:0] vuelo_x;
    reg  [6:0] fase_x;
    wire [7:0] suma_x = fase_x + 8'd80;
    wire [7:0] k_x = suma_x / 8'd48;
    wire entra_x = s_d_valid & s_d_ready;
    assign credito_d = ({1'b0, f_x_ocupacion} + vuelo_x + 8'd2) <= 8'd64;
    always @(posedge clk)
        if (rst_nucleo) begin
            vuelo_x <= 8'd0;
            fase_x <= 7'd0;
        end else begin
            vuelo_x <= vuelo_x + (entra_x ? k_x : 8'd0) - n_sal_val;
            if (entra_x) fase_x <= suma_x - k_x * 8'd48;
        end

    ofdm_tx #(.A(A), .AP(AP)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .d(n_d),
        .pide(n_pide),
        .sal_val(n_sal_val),
        .sal_ini(n_sal_ini),
        .sal_re(n_sal_re),
        .sal_im(n_sal_im)
    );
endmodule
