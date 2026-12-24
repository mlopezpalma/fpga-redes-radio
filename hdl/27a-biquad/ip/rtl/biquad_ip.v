// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 27a-biquad: la IP «Biquad de segundo orden» sin bus: registros, flujos e interrupción alrededor del
// núcleo biquad. Los envoltorios biquad_axi, biquad_avalon y biquad_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module biquad_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [15:0]   s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          irq
);
    localparam W = 16;
    localparam C = 18;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_x;
    wire [17:0] n_b0;
    wire [17:0] n_b1;
    wire [17:0] n_b2;
    wire [17:0] n_a1;
    wire [17:0] n_a2;
    wire n_modo;
    wire n_re;
    wire n_sat;
    wire n_val_sal;
    wire [15:0] n_y;
    wire n_desb;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h27A00100;
    reg  c_ctrl_modo;
    reg  c_ctrl_re;
    reg  c_ctrl_sat;
    reg  c_ctrl_irq_en;
    reg  c_estado_desb;
    reg  [17:0] c_b0_valor;
    reg  [17:0] c_b1_valor;
    reg  [17:0] c_b2_valor;
    reg  [17:0] c_a1_valor;
    reg  [17:0] c_a2_valor;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = n_desb;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_modo <= 1'd0;
            c_ctrl_re <= 1'd0;
            c_ctrl_sat <= 1'd1;
            c_ctrl_irq_en <= 1'd0;
            c_estado_desb <= 1'd0;
            c_b0_valor <= 18'd65536;
            c_b1_valor <= 18'd0;
            c_b2_valor <= 18'd0;
            c_a1_valor <= 18'd0;
            c_a2_valor <= 18'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_modo <= (c_ctrl_modo & ~m[0]) | wm[0];
                        c_ctrl_re <= (c_ctrl_re & ~m[1]) | wm[1];
                        c_ctrl_sat <= (c_ctrl_sat & ~m[2]) | wm[2];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[3]) | wm[3];
                    end
                    3'd3: begin   // B0
                        c_b0_valor <= (c_b0_valor & ~m[17:0]) | wm[17:0];
                    end
                    3'd4: begin   // B1
                        c_b1_valor <= (c_b1_valor & ~m[17:0]) | wm[17:0];
                    end
                    3'd5: begin   // B2
                        c_b2_valor <= (c_b2_valor & ~m[17:0]) | wm[17:0];
                    end
                    3'd6: begin   // A1
                        c_a1_valor <= (c_a1_valor & ~m[17:0]) | wm[17:0];
                    end
                    3'd7: begin   // A2
                        c_a2_valor <= (c_a2_valor & ~m[17:0]) | wm[17:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd2) ? wm[0] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5, 3'd6, 3'd7: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {28'd0, c_ctrl_irq_en, c_ctrl_sat, c_ctrl_re, c_ctrl_modo};   // CTRL
            3'd2: rd_data = {31'd0, c_estado_desb};   // ESTADO
            3'd3: rd_data = {14'd0, c_b0_valor};   // B0
            3'd4: rd_data = {14'd0, c_b1_valor};   // B1
            3'd5: rd_data = {14'd0, c_b2_valor};   // B2
            3'd6: rd_data = {14'd0, c_a1_valor};   // A1
            3'd7: rd_data = {14'd0, c_a2_valor};   // A2
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_modo = c_ctrl_modo;
    assign n_re = c_ctrl_re;
    assign n_sat = c_ctrl_sat;
    assign n_b0 = c_b0_valor;
    assign n_b1 = c_b1_valor;
    assign n_b2 = c_b2_valor;
    assign n_a1 = c_a1_valor;
    assign n_a2 = c_a2_valor;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_val_ent = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_sal & f_y_llena;
    biquad_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_val_sal;
    assign irq = (c_estado_desb & c_ctrl_irq_en);

    biquad #(.W(W), .C(C)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .x(n_x),
        .b0(n_b0),
        .b1(n_b1),
        .b2(n_b2),
        .a1(n_a1),
        .a2(n_a2),
        .modo(n_modo),
        .re(n_re),
        .sat(n_sat),
        .val_sal(n_val_sal),
        .y(n_y),
        .desb(n_desb)
    );
endmodule
