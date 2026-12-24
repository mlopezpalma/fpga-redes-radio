// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 38a-cuadratura: la IP «Decodificador de encoder en cuadratura» sin bus: registros, flujos e interrupción alrededor del
// núcleo cuadratura. Los envoltorios cuadratura_axi, cuadratura_avalon y cuadratura_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module cuadratura_ip (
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
    output wire          m_v_valid,
    input  wire          m_v_ready,
    output wire [39:0]   m_v_data,
    input  wire          a,
    input  wire          b,
    input  wire          muestra
);
    localparam PW = 32;
    localparam VW = 16;
    localparam TW = 24;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_a;
    wire n_b;
    wire n_muestra;
    wire [31:0] n_pos;
    wire [15:0] n_vel;
    wire [23:0] n_per;
    wire n_sentido;
    wire n_val;
    wire n_err;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h38A00100;
    wire [31:0] c_pos_valor;
    wire c_estado_sentido;
    wire c_estado_err;
    reg  c_estado_desb;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_v_ocupacion;
    wire f_v_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_v_desborde;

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
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = c_pos_valor;   // POS
            2'd2: rd_data = {19'd0, c_estado_ocupacion, 5'd0, c_estado_desb, c_estado_err, c_estado_sentido};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_pos_valor = n_pos;
    assign c_estado_sentido = n_sentido;
    assign c_estado_err = n_err;
    assign c_estado_ocupacion = f_v_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida v
    wire [39:0] e_v = {n_per, n_vel};
    wire [39:0] d_v = e_v;
    wire [39:0] f_v_din = {d_v};
    wire [39:0] f_v_dout;
    wire f_v_llena, f_v_vacia;
    assign f_v_desborde = n_val & f_v_llena;
    cuadratura_fifo #(.W(40), .AW(4)) fifo_v (
        .clk(clk), .rst(rst_nucleo), .push(n_val), .din(f_v_din), .full(f_v_llena),
        .pop(m_v_ready), .dout(f_v_dout), .empty(f_v_vacia), .count(f_v_ocupacion));
    assign m_v_valid = ~f_v_vacia;
    assign m_v_data = f_v_dout[39:0];
    assign n_a = a;
    assign n_b = b;
    assign n_muestra = muestra;

    cuadratura #(.PW(PW), .VW(VW), .TW(TW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .a(n_a),
        .b(n_b),
        .muestra(n_muestra),
        .pos(n_pos),
        .vel(n_vel),
        .per(n_per),
        .sentido(n_sentido),
        .val(n_val),
        .err(n_err)
    );
endmodule
