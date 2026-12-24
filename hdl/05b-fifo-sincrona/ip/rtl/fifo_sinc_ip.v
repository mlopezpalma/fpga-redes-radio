// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 05b-fifo-sincrona: la IP «FIFO síncrona de 512 palabras» sin bus: registros, flujos e interrupción alrededor del
// núcleo fifo_sincrona. Los envoltorios fifo_sinc_axi, fifo_sinc_avalon y fifo_sinc_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module fifo_sinc_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [15:0]   s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data
);
    localparam W = 16;
    localparam AW = 9;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_esc;
    wire [15:0] n_din;
    wire n_lee;
    wire [15:0] n_dout;
    wire n_valido;
    wire n_llena;
    wire n_vacia;
    wire [9:0] n_ocupacion;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h5B00100;
    localparam [15:0] c_profundidad_valor = 1 << AW;
    wire [9:0] c_ocupacion_valor;
    wire c_estado_vacia;
    wire c_estado_llena;
    wire [2:0] c_estado_salida;
    wire rst_nucleo = rst;
    wire [2:0] f_y_ocupacion;
    wire f_y_desborde;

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
            2'd0, 2'd1, 2'd2, 2'd3: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {16'd0, c_profundidad_valor};   // PROFUNDIDAD
            2'd2: rd_data = {22'd0, c_ocupacion_valor};   // OCUPACION
            2'd3: rd_data = {21'd0, c_estado_salida, 6'd0, c_estado_llena, c_estado_vacia};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_ocupacion_valor = n_ocupacion;
    assign c_estado_vacia = n_vacia;
    assign c_estado_llena = n_llena;
    assign c_estado_salida = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = (~n_llena);
    assign n_esc = s_x_valid & s_x_ready;
    assign n_din = s_x_data[15:0];
    // ---- flujo de salida y
    wire [15:0] e_y = n_dout;
    wire [15:0] d_y = e_y;
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_valido & f_y_llena;
    fifo_sinc_fifo #(.W(16), .AW(2)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_valido), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // se pide al núcleo solo si caben las 1 respuestas en camino y esta
    assign n_lee = ({1'b0, f_y_ocupacion} + 4'd2) <= 4'd4;

    fifo_sincrona #(.W(W), .AW(AW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .esc(n_esc),
        .din(n_din),
        .lee(n_lee),
        .dout(n_dout),
        .valido(n_valido),
        .llena(n_llena),
        .vacia(n_vacia),
        .ocupacion(n_ocupacion)
    );
endmodule
