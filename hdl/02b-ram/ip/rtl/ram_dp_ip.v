// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 02b-ram: la IP «RAM de doble puerto de 1024 × 16 bits» sin bus: registros, flujos e interrupción alrededor del
// núcleo ram. Los envoltorios ram_dp_axi, ram_dp_avalon y ram_dp_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module ram_dp_ip (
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
    input  wire          s_esc_valid,
    output wire          s_esc_ready,
    input  wire [31:0]   s_esc_data,
    input  wire          s_dir_valid,
    output wire          s_dir_ready,
    input  wire [15:0]   s_dir_data,
    output wire          m_dato_valid,
    input  wire          m_dato_ready,
    output wire [15:0]   m_dato_data
);
    localparam AW = 10;
    localparam W = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_we;
    wire [9:0] n_waddr;
    wire [15:0] n_wdata;
    wire n_re;
    wire [9:0] n_raddr;
    wire [15:0] n_rdata;
    wire n_rval;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h2B00100;
    localparam [15:0] c_palabras_valor = 1 << AW;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_dato_ocupacion;
    wire f_dato_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            2'd1: rd_data = {16'd0, c_palabras_valor};   // PALABRAS
            2'd2: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_dato_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada esc
    assign s_esc_ready = 1'b1;
    assign n_we = s_esc_valid & s_esc_ready;
    assign n_wdata = s_esc_data[15:0];
    assign n_waddr = s_esc_data[25:16];
    // ---- flujo de entrada dir
    assign s_dir_ready = credito_dir;
    assign n_re = s_dir_valid & s_dir_ready;
    assign n_raddr = s_dir_data[9:0];
    // ---- flujo de salida dato
    wire [15:0] e_dato = n_rdata;
    wire [15:0] d_dato = e_dato;
    wire [15:0] f_dato_din = {d_dato};
    wire [15:0] f_dato_dout;
    wire f_dato_llena, f_dato_vacia;
    assign f_dato_desborde = n_rval & f_dato_llena;
    ram_dp_fifo #(.W(16), .AW(4)) fifo_dato (
        .clk(clk), .rst(rst_nucleo), .push(n_rval), .din(f_dato_din), .full(f_dato_llena),
        .pop(m_dato_ready), .dout(f_dato_dout), .empty(f_dato_vacia), .count(f_dato_ocupacion));
    assign m_dato_valid = ~f_dato_vacia;
    assign m_dato_data = f_dato_dout[15:0];
    // crédito: cada palabra aceptada en dir saldrá por dato; en camino + en el FIFO < 16
    reg  [5:0] vuelo_dato;
    assign credito_dir = ({1'b0, f_dato_ocupacion} + vuelo_dato) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_dato <= 6'd0;
        else vuelo_dato <= vuelo_dato + (s_dir_valid & s_dir_ready) - n_rval;

    ram #(.AW(AW), .W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .we(n_we),
        .waddr(n_waddr),
        .wdata(n_wdata),
        .re(n_re),
        .raddr(n_raddr),
        .rdata(n_rdata),
        .rval(n_rval)
    );
endmodule
