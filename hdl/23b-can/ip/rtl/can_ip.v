// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 23b-can: la IP «Nodo CAN 2.0A» sin bus: registros, flujos e interrupción alrededor del
// núcleo can_nodo. Los envoltorios can_axi, can_avalon y can_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module can_ip #(
    parameter BRP = 2,
    parameter TSEG1 = 6,
    parameter TSEG2 = 3,
    parameter SJW = 2
) (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [3:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [3:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    output wire          irq,
    output wire          can_tx,
    input  wire          can_rx
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_can_rx;
    wire n_can_tx;
    wire n_tx_pet;
    wire [10:0] n_tx_id;
    wire [3:0] n_tx_dlc;
    wire [63:0] n_tx_datos;
    wire n_tx_pend;
    wire n_tx_hecho;
    wire n_tx_perdido;
    wire n_rx_val;
    wire [10:0] n_rx_id;
    wire [3:0] n_rx_dlc;
    wire [63:0] n_rx_datos;
    wire n_rx_err;
    wire n_pm;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h23B00100;
    reg  c_ctrl_envia;
    reg  c_ctrl_irq_en;
    wire c_estado_pend;
    reg  c_estado_hecho;
    reg  c_estado_perdido;
    reg  c_estado_rx;
    reg  c_estado_err;
    reg  [10:0] c_tx_id_valor;
    reg  [3:0] c_tx_dlc_valor;
    reg  [31:0] c_tx_datos_alto_valor;
    reg  [31:0] c_tx_datos_bajo_valor;
    wire [10:0] c_rx_id_valor;
    wire [3:0] c_rx_dlc_valor;
    wire [31:0] c_rx_datos_alto_valor;
    wire [31:0] c_rx_datos_bajo_valor;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_hecho = n_tx_hecho;
    wire ps_c_estado_perdido = n_tx_perdido;
    wire ps_c_estado_rx = n_rx_val;
    wire ps_c_estado_err = n_rx_err;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_envia <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_hecho <= 1'd0;
            c_estado_perdido <= 1'd0;
            c_estado_rx <= 1'd0;
            c_estado_err <= 1'd0;
            c_tx_id_valor <= 11'd0;
            c_tx_dlc_valor <= 4'd0;
            c_tx_datos_alto_valor <= 32'd0;
            c_tx_datos_bajo_valor <= 32'd0;
        end else begin
            c_ctrl_envia <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    4'd1: begin   // CTRL
                        c_ctrl_envia <= wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    4'd3: begin   // TX_ID
                        c_tx_id_valor <= (c_tx_id_valor & ~m[10:0]) | wm[10:0];
                    end
                    4'd4: begin   // TX_DLC
                        c_tx_dlc_valor <= (c_tx_dlc_valor & ~m[3:0]) | wm[3:0];
                    end
                    4'd5: begin   // TX_DATOS_ALTO
                        c_tx_datos_alto_valor <= (c_tx_datos_alto_valor & ~m[31:0]) | wm[31:0];
                    end
                    4'd6: begin   // TX_DATOS_BAJO
                        c_tx_datos_bajo_valor <= (c_tx_datos_bajo_valor & ~m[31:0]) | wm[31:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_hecho <= (c_estado_hecho & ~((wr_en && wr_idx == 4'd2) ? wm[1] : 1'd0)) | ps_c_estado_hecho;
            c_estado_perdido <= (c_estado_perdido & ~((wr_en && wr_idx == 4'd2) ? wm[2] : 1'd0)) | ps_c_estado_perdido;
            c_estado_rx <= (c_estado_rx & ~((wr_en && wr_idx == 4'd2) ? wm[3] : 1'd0)) | ps_c_estado_rx;
            c_estado_err <= (c_estado_err & ~((wr_en && wr_idx == 4'd2) ? wm[4] : 1'd0)) | ps_c_estado_err;
        end
    end
    always @(*) begin
        case (wr_idx)
            4'd0, 4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8, 4'd9, 4'd10: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            4'd0: rd_data = c_id_valor;   // ID
            4'd1: rd_data = {30'd0, c_ctrl_irq_en, 1'd0};   // CTRL
            4'd2: rd_data = {27'd0, c_estado_err, c_estado_rx, c_estado_perdido, c_estado_hecho, c_estado_pend};   // ESTADO
            4'd3: rd_data = {21'd0, c_tx_id_valor};   // TX_ID
            4'd4: rd_data = {28'd0, c_tx_dlc_valor};   // TX_DLC
            4'd5: rd_data = c_tx_datos_alto_valor;   // TX_DATOS_ALTO
            4'd6: rd_data = c_tx_datos_bajo_valor;   // TX_DATOS_BAJO
            4'd7: rd_data = {21'd0, c_rx_id_valor};   // RX_ID
            4'd8: rd_data = {28'd0, c_rx_dlc_valor};   // RX_DLC
            4'd9: rd_data = c_rx_datos_alto_valor;   // RX_DATOS_ALTO
            4'd10: rd_data = c_rx_datos_bajo_valor;   // RX_DATOS_BAJO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_tx_pet = c_ctrl_envia;
    assign c_estado_pend = n_tx_pend;
    assign n_tx_id = c_tx_id_valor;
    assign n_tx_dlc = c_tx_dlc_valor;
    assign n_tx_datos[63:32] = c_tx_datos_alto_valor;
    assign n_tx_datos[31:0] = c_tx_datos_bajo_valor;
    assign c_rx_id_valor = n_rx_id;
    assign c_rx_dlc_valor = n_rx_dlc;
    assign c_rx_datos_alto_valor = n_rx_datos[63:32];
    assign c_rx_datos_bajo_valor = n_rx_datos[31:0];
    assign n_rst = rst_nucleo;
    assign irq = (c_estado_hecho & c_ctrl_irq_en) | (c_estado_rx & c_ctrl_irq_en) | (c_estado_err & c_ctrl_irq_en);
    assign can_tx = n_can_tx;
    assign n_can_rx = can_rx;

    can_nodo #(.BRP(BRP), .TSEG1(TSEG1), .TSEG2(TSEG2), .SJW(SJW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .can_rx(n_can_rx),
        .can_tx(n_can_tx),
        .tx_pet(n_tx_pet),
        .tx_id(n_tx_id),
        .tx_dlc(n_tx_dlc),
        .tx_datos(n_tx_datos),
        .tx_pend(n_tx_pend),
        .tx_hecho(n_tx_hecho),
        .tx_perdido(n_tx_perdido),
        .rx_val(n_rx_val),
        .rx_id(n_rx_id),
        .rx_dlc(n_rx_dlc),
        .rx_datos(n_rx_datos),
        .rx_err(n_rx_err),
        .pm(n_pm)
    );
endmodule
