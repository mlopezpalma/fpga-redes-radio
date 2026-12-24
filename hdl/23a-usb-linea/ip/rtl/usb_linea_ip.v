// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 23a-usb-linea: la IP «Línea USB de velocidad completa» sin bus: registros, flujos e interrupción alrededor del
// núcleo usb_linea. Los envoltorios usb_linea_axi, usb_linea_avalon y usb_linea_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module usb_linea_ip (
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
    input  wire          s_tx_valid,
    output wire          s_tx_ready,
    input  wire [7:0]    s_tx_data,
    input  wire          s_tx_last,
    input  wire          s_tx_user,
    output wire          m_rx_valid,
    input  wire          m_rx_ready,
    output wire [7:0]    m_rx_data,
    output wire          irq,
    output wire          dp_o,
    output wire          dn_o,
    output wire          oe,
    input  wire          dp_i,
    input  wire          dn_i
);
    localparam S = 2;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_tx_val;
    wire [7:0] n_tx_dato;
    wire n_tx_ultimo;
    wire n_tx_crc16;
    wire n_tx_listo;
    wire n_dp_o;
    wire n_dn_o;
    wire n_oe;
    wire n_dp_i;
    wire n_dn_i;
    wire n_rx_val;
    wire [7:0] n_rx_dato;
    wire n_rx_activo;
    wire n_rx_fin;
    wire n_rx_crc16_ok;
    wire n_rx_crc5_ok;
    wire n_rx_err;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h23A00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_fin;
    reg  c_estado_err;
    reg  c_estado_desb;
    wire c_estado_activo;
    wire [6:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [6:0] f_rx_ocupacion;
    wire f_rx_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_fin = n_rx_fin;
    wire ps_c_estado_err = n_rx_err;
    wire ps_c_estado_desb = f_rx_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_fin <= 1'd0;
            c_estado_err <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_fin <= (c_estado_fin & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_fin;
            c_estado_err <= (c_estado_err & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_err;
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
            2'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd2: rd_data = {17'd0, c_estado_ocupacion, 4'd0, c_estado_activo, c_estado_desb, c_estado_err, c_estado_fin};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_activo = n_rx_activo;
    assign c_estado_ocupacion = f_rx_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada tx
    assign n_tx_val = s_tx_valid & 1'b1;
    assign s_tx_ready = n_tx_listo & 1'b1;
    assign n_tx_dato = s_tx_data[7:0];
    assign n_tx_ultimo = s_tx_last;
    assign n_tx_crc16 = s_tx_user;
    // ---- flujo de salida rx
    wire [7:0] e_rx = n_rx_dato;
    wire [7:0] d_rx = e_rx;
    wire [7:0] f_rx_din = {d_rx};
    wire [7:0] f_rx_dout;
    wire f_rx_llena, f_rx_vacia;
    assign f_rx_desborde = n_rx_val & f_rx_llena;
    usb_linea_fifo #(.W(8), .AW(6)) fifo_rx (
        .clk(clk), .rst(rst_nucleo), .push(n_rx_val), .din(f_rx_din), .full(f_rx_llena),
        .pop(m_rx_ready), .dout(f_rx_dout), .empty(f_rx_vacia), .count(f_rx_ocupacion));
    assign m_rx_valid = ~f_rx_vacia;
    assign m_rx_data = f_rx_dout[7:0];
    assign irq = (c_estado_fin & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);
    assign dp_o = n_dp_o;
    assign dn_o = n_dn_o;
    assign oe = n_oe;
    assign n_dp_i = dp_i;
    assign n_dn_i = dn_i;

    usb_linea #(.S(S)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .tx_val(n_tx_val),
        .tx_dato(n_tx_dato),
        .tx_ultimo(n_tx_ultimo),
        .tx_crc16(n_tx_crc16),
        .tx_listo(n_tx_listo),
        .dp_o(n_dp_o),
        .dn_o(n_dn_o),
        .oe(n_oe),
        .dp_i(n_dp_i),
        .dn_i(n_dn_i),
        .rx_val(n_rx_val),
        .rx_dato(n_rx_dato),
        .rx_activo(n_rx_activo),
        .rx_fin(n_rx_fin),
        .rx_crc16_ok(n_rx_crc16_ok),
        .rx_crc5_ok(n_rx_crc5_ok),
        .rx_err(n_rx_err)
    );
endmodule
