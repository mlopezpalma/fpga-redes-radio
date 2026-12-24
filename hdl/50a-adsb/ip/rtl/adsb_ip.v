// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 50a-adsb: la IP «Receptor Mode S / ADS-B» sin bus: registros, flujos e interrupción alrededor del
// núcleo adsb_rx. Los envoltorios adsb_axi, adsb_avalon y adsb_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module adsb_ip (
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
    input  wire          s_iq_valid,
    output wire          s_iq_ready,
    input  wire [23:0]   s_iq_data,
    output wire          m_msg_valid,
    input  wire          m_msg_ready,
    output wire [143:0]  m_msg_data,
    output wire          irq
);
    localparam W = 12;
    localparam K = 4;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [11:0] n_i_in;
    wire [11:0] n_q_in;
    wire n_val_in;
    wire [13:0] n_umbral;
    wire [111:0] n_msg;
    wire n_largo;
    wire [23:0] n_sindrome;
    wire n_msg_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h50A00100;
    reg  [13:0] c_umbral_valor;
    reg  c_ctrl_irq_en;
    reg  c_estado_msg;
    reg  c_estado_desb;
    wire [3:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [3:0] f_msg_ocupacion;
    wire f_msg_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_msg = n_msg_val;
    wire ps_c_estado_desb = f_msg_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_umbral_valor <= 14'd120;
            c_ctrl_irq_en <= 1'd0;
            c_estado_msg <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // UMBRAL
                        c_umbral_valor <= (c_umbral_valor & ~m[13:0]) | wm[13:0];
                    end
                    3'd2: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_msg <= (c_estado_msg & ~((wr_en && wr_idx == 3'd3) ? wm[0] : 1'd0)) | ps_c_estado_msg;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd3) ? wm[1] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {18'd0, c_umbral_valor};   // UMBRAL
            3'd2: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd3: rd_data = {30'd0, c_estado_desb, c_estado_msg};   // ESTADO
            3'd4: rd_data = {28'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_umbral = c_umbral_valor;
    assign c_ocupacion_valor = f_msg_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada iq
    assign s_iq_ready = 1'b1;
    assign n_val_in = s_iq_valid & s_iq_ready;
    assign n_i_in = s_iq_data[11:0];
    assign n_q_in = s_iq_data[23:12];
    // ---- flujo de salida msg
    wire [136:0] e_msg = {n_largo, n_sindrome, n_msg};
    wire [143:0] d_msg = e_msg;
    wire [143:0] f_msg_din = {d_msg};
    wire [143:0] f_msg_dout;
    wire f_msg_llena, f_msg_vacia;
    assign f_msg_desborde = n_msg_val & f_msg_llena;
    adsb_fifo #(.W(144), .AW(3)) fifo_msg (
        .clk(clk), .rst(rst_nucleo), .push(n_msg_val), .din(f_msg_din), .full(f_msg_llena),
        .pop(m_msg_ready), .dout(f_msg_dout), .empty(f_msg_vacia), .count(f_msg_ocupacion));
    assign m_msg_valid = ~f_msg_vacia;
    assign m_msg_data = f_msg_dout[143:0];
    assign irq = (c_estado_msg & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    adsb_rx #(.W(W), .K(K)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .i_in(n_i_in),
        .q_in(n_q_in),
        .val_in(n_val_in),
        .umbral(n_umbral),
        .msg(n_msg),
        .largo(n_largo),
        .sindrome(n_sindrome),
        .msg_val(n_msg_val)
    );
endmodule
