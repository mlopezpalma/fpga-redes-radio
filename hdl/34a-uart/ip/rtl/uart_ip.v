// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 34a-uart: la IP «UART 8N1 con sobremuestreo» sin bus: registros, flujos e interrupción alrededor del
// núcleo uart. Los envoltorios uart_axi, uart_avalon y uart_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module uart_ip #(
    parameter F_CLK = 100000000,
    parameter BAUD = 115200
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
    input  wire          s_tx_valid,
    output wire          s_tx_ready,
    input  wire [7:0]    s_tx_data,
    output wire          m_rx_valid,
    input  wire          m_rx_ready,
    output wire [7:0]    m_rx_data,
    output wire          irq,
    output wire          txd,
    input  wire          rxd
);
    localparam OS = 16;
    localparam ACC = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [7:0] n_tx_dato;
    wire n_tx_val;
    wire n_tx_listo;
    wire n_txd;
    wire n_rxd;
    wire [7:0] n_rx_dato;
    wire n_rx_val;
    wire n_rx_err;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h34A00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_rx;
    reg  c_estado_err;
    reg  c_estado_desb;
    wire c_estado_tx_listo;
    wire [4:0] c_ocup_rx_valor;
    wire rst_nucleo = rst;
    wire [4:0] f_rx_ocupacion;
    wire f_rx_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_rx = n_rx_val;
    wire ps_c_estado_err = n_rx_err;
    wire ps_c_estado_desb = f_rx_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_rx <= 1'd0;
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
            c_estado_rx <= (c_estado_rx & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_rx;
            c_estado_err <= (c_estado_err & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_err;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd2: rd_data = {28'd0, c_estado_tx_listo, c_estado_desb, c_estado_err, c_estado_rx};   // ESTADO
            2'd3: rd_data = {27'd0, c_ocup_rx_valor};   // OCUP_RX
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_tx_listo = n_tx_listo;
    assign c_ocup_rx_valor = f_rx_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada tx
    assign s_tx_ready = (n_tx_listo);
    assign n_tx_val = s_tx_valid & s_tx_ready;
    assign n_tx_dato = s_tx_data[7:0];
    // ---- flujo de salida rx
    wire [7:0] e_rx = n_rx_dato;
    wire [7:0] d_rx = e_rx;
    wire [7:0] f_rx_din = {d_rx};
    wire [7:0] f_rx_dout;
    wire f_rx_llena, f_rx_vacia;
    assign f_rx_desborde = n_rx_val & f_rx_llena;
    uart_fifo #(.W(8), .AW(4)) fifo_rx (
        .clk(clk), .rst(rst_nucleo), .push(n_rx_val), .din(f_rx_din), .full(f_rx_llena),
        .pop(m_rx_ready), .dout(f_rx_dout), .empty(f_rx_vacia), .count(f_rx_ocupacion));
    assign m_rx_valid = ~f_rx_vacia;
    assign m_rx_data = f_rx_dout[7:0];
    assign irq = (c_estado_rx & c_ctrl_irq_en) | (c_estado_err & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);
    assign txd = n_txd;
    assign n_rxd = rxd;

    uart #(.F_CLK(F_CLK), .BAUD(BAUD), .OS(OS), .ACC(ACC)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .tx_dato(n_tx_dato),
        .tx_val(n_tx_val),
        .tx_listo(n_tx_listo),
        .txd(n_txd),
        .rxd(n_rxd),
        .rx_dato(n_rx_dato),
        .rx_val(n_rx_val),
        .rx_err(n_rx_err)
    );
endmodule
