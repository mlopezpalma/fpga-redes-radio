// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 34b-spi: la IP «Maestro SPI» sin bus: registros, flujos e interrupción alrededor del
// núcleo spi. Los envoltorios spi_axi, spi_avalon y spi_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module spi_ip (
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
    output wire          m_rx_valid,
    input  wire          m_rx_ready,
    output wire [7:0]    m_rx_data,
    output wire          sck,
    output wire          mosi,
    input  wire          miso,
    output wire          cs_n
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_inicio;
    wire [7:0] n_tx_dato;
    wire n_ultimo;
    wire n_cpol;
    wire n_cpha;
    wire [7:0] n_div;
    wire n_listo;
    wire [7:0] n_rx_dato;
    wire n_rx_val;
    wire n_sck;
    wire n_mosi;
    wire n_miso;
    wire n_cs_n;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h34B00100;
    reg  c_modo_cpha;
    reg  c_modo_cpol;
    reg  [7:0] c_div_valor;
    wire c_estado_listo;
    wire [4:0] c_estado_ocup_rx;
    wire rst_nucleo = rst;
    wire [4:0] f_rx_ocupacion;
    wire f_rx_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_modo_cpha <= 1'd0;
            c_modo_cpol <= 1'd0;
            c_div_valor <= 8'd50;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // MODO
                        c_modo_cpha <= (c_modo_cpha & ~m[0]) | wm[0];
                        c_modo_cpol <= (c_modo_cpol & ~m[1]) | wm[1];
                    end
                    2'd2: begin   // DIV
                        c_div_valor <= (c_div_valor & ~m[7:0]) | wm[7:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            2'd1: rd_data = {30'd0, c_modo_cpol, c_modo_cpha};   // MODO
            2'd2: rd_data = {24'd0, c_div_valor};   // DIV
            2'd3: rd_data = {19'd0, c_estado_ocup_rx, 7'd0, c_estado_listo};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_cpha = c_modo_cpha;
    assign n_cpol = c_modo_cpol;
    assign n_div = c_div_valor;
    assign c_estado_listo = n_listo;
    assign c_estado_ocup_rx = f_rx_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada tx
    assign s_tx_ready = (n_listo) & credito_tx;
    assign n_inicio = s_tx_valid & s_tx_ready;
    assign n_tx_dato = s_tx_data[7:0];
    assign n_ultimo = s_tx_last;
    // ---- flujo de salida rx
    wire [7:0] e_rx = n_rx_dato;
    wire [7:0] d_rx = e_rx;
    wire [7:0] f_rx_din = {d_rx};
    wire [7:0] f_rx_dout;
    wire f_rx_llena, f_rx_vacia;
    assign f_rx_desborde = n_rx_val & f_rx_llena;
    spi_fifo #(.W(8), .AW(4)) fifo_rx (
        .clk(clk), .rst(rst_nucleo), .push(n_rx_val), .din(f_rx_din), .full(f_rx_llena),
        .pop(m_rx_ready), .dout(f_rx_dout), .empty(f_rx_vacia), .count(f_rx_ocupacion));
    assign m_rx_valid = ~f_rx_vacia;
    assign m_rx_data = f_rx_dout[7:0];
    // crédito: cada palabra aceptada en tx saldrá por rx; en camino + en el FIFO < 16
    reg  [5:0] vuelo_rx;
    assign credito_tx = ({1'b0, f_rx_ocupacion} + vuelo_rx) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_rx <= 6'd0;
        else vuelo_rx <= vuelo_rx + (s_tx_valid & s_tx_ready) - n_rx_val;
    assign sck = n_sck;
    assign mosi = n_mosi;
    assign n_miso = miso;
    assign cs_n = n_cs_n;

    spi nucleo (
        .clk(clk),
        .rst(n_rst),
        .inicio(n_inicio),
        .tx_dato(n_tx_dato),
        .ultimo(n_ultimo),
        .cpol(n_cpol),
        .cpha(n_cpha),
        .div(n_div),
        .listo(n_listo),
        .rx_dato(n_rx_dato),
        .rx_val(n_rx_val),
        .sck(n_sck),
        .mosi(n_mosi),
        .miso(n_miso),
        .cs_n(n_cs_n)
    );
endmodule
