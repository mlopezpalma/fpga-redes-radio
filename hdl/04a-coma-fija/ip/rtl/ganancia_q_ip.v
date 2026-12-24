// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 04a-coma-fija: la IP «Ganancia en coma fija Q1.15» sin bus: registros, flujos e interrupción alrededor del
// núcleo coma_fija. Los envoltorios ganancia_q_axi, ganancia_q_avalon y ganancia_q_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module ganancia_q_ip (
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
    input  wire          s_a_valid,
    output wire          s_a_ready,
    input  wire [15:0]   s_a_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          irq
);
    localparam WA = 16;
    localparam FA = 15;
    localparam WB = 16;
    localparam FB = 15;
    localparam WO = 16;
    localparam FO = 15;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_a;
    wire [15:0] n_b;
    wire [1:0] n_modo;
    wire n_sat;
    wire n_val_sal;
    wire [15:0] n_y;
    wire n_desb;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h4A00100;
    reg  [1:0] c_ctrl_modo;
    reg  c_ctrl_sat;
    reg  c_ctrl_irq_en;
    reg  [15:0] c_b_valor;
    reg  c_estado_desb;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = n_desb;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_modo <= 2'd2;
            c_ctrl_sat <= 1'd1;
            c_ctrl_irq_en <= 1'd0;
            c_b_valor <= 16'd32767;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_modo <= (c_ctrl_modo & ~m[1:0]) | wm[1:0];
                        c_ctrl_sat <= (c_ctrl_sat & ~m[2]) | wm[2];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[3]) | wm[3];
                    end
                    2'd2: begin   // B
                        c_b_valor <= (c_b_valor & ~m[15:0]) | wm[15:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd3) ? wm[0] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {28'd0, c_ctrl_irq_en, c_ctrl_sat, c_ctrl_modo};   // CTRL
            2'd2: rd_data = {16'd0, c_b_valor};   // B
            2'd3: rd_data = {19'd0, c_estado_ocupacion, 7'd0, c_estado_desb};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_modo = c_ctrl_modo;
    assign n_sat = c_ctrl_sat;
    assign n_b = c_b_valor;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada a
    assign s_a_ready = credito_a;
    assign n_val_ent = s_a_valid & s_a_ready;
    assign n_a = s_a_data[15:0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_sal & f_y_llena;
    ganancia_q_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // crédito: cada palabra aceptada en a saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_a = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_a_valid & s_a_ready) - n_val_sal;
    assign irq = (c_estado_desb & c_ctrl_irq_en);

    coma_fija #(.WA(WA), .FA(FA), .WB(WB), .FB(FB), .WO(WO), .FO(FO)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .a(n_a),
        .b(n_b),
        .modo(n_modo),
        .sat(n_sat),
        .val_sal(n_val_sal),
        .y(n_y),
        .desb(n_desb)
    );
endmodule
