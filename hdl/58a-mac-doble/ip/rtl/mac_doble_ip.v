// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 58a-mac-doble: la IP «Dos productos escalares INT8 con un multiplicador» sin bus: registros, flujos e interrupción alrededor del
// núcleo mac_doble. Los envoltorios mac_doble_axi, mac_doble_avalon y mac_doble_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module mac_doble_ip (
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
    input  wire          s_trio_valid,
    output wire          s_trio_ready,
    input  wire [23:0]   s_trio_data,
    input  wire          s_trio_last,
    input  wire          s_trio_user,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          irq
);
    localparam NLOG = 10;
    localparam G = 7;
    localparam WA = 26;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val;
    wire n_primero;
    wire n_ultimo;
    wire [7:0] n_a;
    wire [7:0] n_w1;
    wire [7:0] n_w2;
    wire [4:0] n_desp;
    wire n_relu;
    wire [7:0] n_y1;
    wire [7:0] n_y2;
    wire [25:0] n_acc1;
    wire [25:0] n_acc2;
    wire n_val_sal;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h58A00100;
    reg  [4:0] c_ctrl_desp;
    reg  c_ctrl_relu;
    reg  c_ctrl_irq_en;
    reg  c_estado_y;
    reg  c_estado_desb;
    wire [4:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_y = n_val_sal;
    wire ps_c_estado_desb = f_y_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_desp <= 5'd0;
            c_ctrl_relu <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_y <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_desp <= (c_ctrl_desp & ~m[4:0]) | wm[4:0];
                        c_ctrl_relu <= (c_ctrl_relu & ~m[5]) | wm[5];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[6]) | wm[6];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_y <= (c_estado_y & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_y;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {25'd0, c_ctrl_irq_en, c_ctrl_relu, c_ctrl_desp};   // CTRL
            2'd2: rd_data = {30'd0, c_estado_desb, c_estado_y};   // ESTADO
            2'd3: rd_data = {27'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_desp = c_ctrl_desp;
    assign n_relu = c_ctrl_relu;
    assign c_ocupacion_valor = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada trio
    assign s_trio_ready = 1'b1;
    assign n_val = s_trio_valid & s_trio_ready;
    assign n_a = s_trio_data[7:0];
    assign n_w1 = s_trio_data[15:8];
    assign n_w2 = s_trio_data[23:16];
    assign n_ultimo = s_trio_last;
    assign n_primero = s_trio_user;
    // ---- flujo de salida y
    wire [15:0] e_y = {n_y2, n_y1};
    wire [15:0] d_y = e_y;
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_sal & f_y_llena;
    mac_doble_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    assign irq = (c_estado_y & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    mac_doble #(.NLOG(NLOG), .G(G), .WA(WA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val(n_val),
        .primero(n_primero),
        .ultimo(n_ultimo),
        .a(n_a),
        .w1(n_w1),
        .w2(n_w2),
        .desp(n_desp),
        .relu(n_relu),
        .y1(n_y1),
        .y2(n_y2),
        .acc1(n_acc1),
        .acc2(n_acc2),
        .val_sal(n_val_sal)
    );
endmodule
