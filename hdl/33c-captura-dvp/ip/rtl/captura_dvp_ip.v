// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 33c-captura-dvp: la IP «Captura del puerto DVP de una cámara» sin bus: registros, flujos e interrupción alrededor del
// núcleo captura. Los envoltorios captura_dvp_axi, captura_dvp_avalon y captura_dvp_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module captura_dvp_ip #(
    parameter Y_IMPAR = 1
) (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          clk_pclk,
    input  wire          rst_pclk,
    input  wire          wr_en,
    input  wire [1:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [1:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [7:0]    m_y_data,
    output wire          m_y_user,
    input  wire          vsync,
    input  wire          href,
    input  wire [7:0]    d
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_vsync;
    wire n_href;
    wire [7:0] n_d;
    wire n_val;
    wire n_sof;
    wire [7:0] n_pix;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h33C00100;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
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
            2'd0, 2'd1: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    reg [4:0] s1_c_estado_ocupacion, s2_c_estado_ocupacion;
    always @(posedge clk) begin s1_c_estado_ocupacion <= f_y_ocupacion; s2_c_estado_ocupacion <= s1_c_estado_ocupacion; end
    assign c_estado_ocupacion = s2_c_estado_ocupacion;
    assign n_rst = rst_pclk;
    // ---- flujo de salida y (reloj pclk)
    wire [7:0] e_y = n_pix;
    wire [7:0] d_y = e_y;
    wire [8:0] f_y_din = {n_sof, d_y};
    wire [8:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val & f_y_llena;
    captura_dvp_fifo #(.W(9), .AW(4)) fifo_y (
        .clk(clk_pclk), .rst(rst_pclk), .push(n_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[7:0];
    assign m_y_user = f_y_dout[8];
    assign n_vsync = vsync;
    assign n_href = href;
    assign n_d = d;

    captura #(.Y_IMPAR(Y_IMPAR)) nucleo (
        .clk(clk_pclk),
        .rst(n_rst),
        .vsync(n_vsync),
        .href(n_href),
        .d(n_d),
        .val(n_val),
        .sof(n_sof),
        .pix(n_pix)
    );
endmodule
