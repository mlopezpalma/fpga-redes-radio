// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 43b-cordic: la IP «CORDIC segmentado en modo rotación» sin bus: registros, flujos e interrupción alrededor del
// núcleo cordic. Los envoltorios cordic_axi, cordic_avalon y cordic_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module cordic_ip (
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
    input  wire          s_v_valid,
    output wire          s_v_ready,
    input  wire [47:0]   s_v_data,
    output wire          m_r_valid,
    input  wire          m_r_ready,
    output wire [55:0]   m_r_data
);
    localparam W = 16;
    localparam ITER = 16;
    localparam G = 4;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_x_ent;
    wire [15:0] n_y_ent;
    wire [15:0] n_z_ent;
    wire n_val_sal;
    wire [17:0] n_x_sal;
    wire [17:0] n_y_sal;
    wire [15:0] n_z_sal;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h43B00100;
    localparam [7:0] c_etapas_valor = ITER;
    wire [5:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [5:0] f_r_ocupacion;
    wire f_r_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_r_desborde;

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
            2'd1: rd_data = {24'd0, c_etapas_valor};   // ETAPAS
            2'd2: rd_data = {23'd0, c_estado_desb, 2'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_r_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada v
    assign s_v_ready = credito_v;
    assign n_val_ent = s_v_valid & s_v_ready;
    assign n_x_ent = s_v_data[15:0];
    assign n_y_ent = s_v_data[31:16];
    assign n_z_ent = s_v_data[47:32];
    // ---- flujo de salida r
    wire [51:0] e_r = {n_z_sal, n_y_sal, n_x_sal};
    wire [55:0] d_r = e_r;
    wire [55:0] f_r_din = {d_r};
    wire [55:0] f_r_dout;
    wire f_r_llena, f_r_vacia;
    assign f_r_desborde = n_val_sal & f_r_llena;
    cordic_fifo #(.W(56), .AW(5)) fifo_r (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_r_din), .full(f_r_llena),
        .pop(m_r_ready), .dout(f_r_dout), .empty(f_r_vacia), .count(f_r_ocupacion));
    assign m_r_valid = ~f_r_vacia;
    assign m_r_data = f_r_dout[55:0];
    // crédito: cada palabra aceptada en v saldrá por r; en camino + en el FIFO < 32
    reg  [6:0] vuelo_r;
    assign credito_v = ({1'b0, f_r_ocupacion} + vuelo_r) < 7'd32;
    always @(posedge clk)
        if (rst_nucleo) vuelo_r <= 7'd0;
        else vuelo_r <= vuelo_r + (s_v_valid & s_v_ready) - n_val_sal;

    cordic #(.W(W), .ITER(ITER), .G(G)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .x_ent(n_x_ent),
        .y_ent(n_y_ent),
        .z_ent(n_z_ent),
        .val_sal(n_val_sal),
        .x_sal(n_x_sal),
        .y_sal(n_y_sal),
        .z_sal(n_z_sal)
    );
endmodule
