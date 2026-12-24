// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 51a-neurona: la IP «Neurona cuantizada de 8 bits» sin bus: registros, flujos e interrupción alrededor del
// núcleo neurona. Los envoltorios neurona_axi, neurona_avalon y neurona_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module neurona_ip (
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
    input  wire          s_par_valid,
    output wire          s_par_ready,
    input  wire [47:0]   s_par_data,
    input  wire          s_par_last,
    input  wire          s_par_user,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [7:0]    m_y_data,
    output wire          irq
);
    localparam BX = 8;
    localparam BW = 8;
    localparam NLOG = 8;
    localparam BM = 16;
    localparam WA = 25;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val;
    wire n_primero;
    wire n_ultimo;
    wire [7:0] n_x;
    wire [7:0] n_w;
    wire [24:0] n_sesgo;
    wire [15:0] n_m0;
    wire [5:0] n_desp;
    wire [7:0] n_y;
    wire n_val_sal;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h51A00100;
    reg  [15:0] c_m0_valor;
    reg  [5:0] c_desp_valor;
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
            c_m0_valor <= 16'd32768;
            c_desp_valor <= 6'd16;
            c_ctrl_irq_en <= 1'd0;
            c_estado_y <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // M0
                        c_m0_valor <= (c_m0_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd2: begin   // DESP
                        c_desp_valor <= (c_desp_valor & ~m[5:0]) | wm[5:0];
                    end
                    3'd3: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_y <= (c_estado_y & ~((wr_en && wr_idx == 3'd4) ? wm[0] : 1'd0)) | ps_c_estado_y;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd4) ? wm[1] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {16'd0, c_m0_valor};   // M0
            3'd2: rd_data = {26'd0, c_desp_valor};   // DESP
            3'd3: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd4: rd_data = {30'd0, c_estado_desb, c_estado_y};   // ESTADO
            3'd5: rd_data = {27'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_m0 = c_m0_valor;
    assign n_desp = c_desp_valor;
    assign c_ocupacion_valor = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada par
    assign s_par_ready = 1'b1;
    assign n_val = s_par_valid & s_par_ready;
    assign n_x = s_par_data[7:0];
    assign n_w = s_par_data[15:8];
    assign n_sesgo = s_par_data[40:16];
    assign n_ultimo = s_par_last;
    assign n_primero = s_par_user;
    // ---- flujo de salida y
    wire [7:0] e_y = n_y;
    wire [7:0] d_y = e_y;
    wire [7:0] f_y_din = {d_y};
    wire [7:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_sal & f_y_llena;
    neurona_fifo #(.W(8), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[7:0];
    assign irq = (c_estado_y & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    neurona #(.BX(BX), .BW(BW), .NLOG(NLOG), .BM(BM), .WA(WA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val(n_val),
        .primero(n_primero),
        .ultimo(n_ultimo),
        .x(n_x),
        .w(n_w),
        .sesgo(n_sesgo),
        .m0(n_m0),
        .desp(n_desp),
        .y(n_y),
        .val_sal(n_val_sal)
    );
endmodule
