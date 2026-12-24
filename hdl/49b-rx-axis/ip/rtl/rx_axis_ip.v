// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 49b-rx-axis: la IP «Ruta de recepción del AD9361 al DMA» sin bus: registros, flujos e interrupción alrededor del
// núcleo rx_axis. Los envoltorios rx_axis_axi, rx_axis_avalon y rx_axis_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module rx_axis_ip #(
    parameter PAQ = 256
) (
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
    output wire          m_iq_valid,
    input  wire          m_iq_ready,
    output wire [31:0]   m_iq_data,
    output wire          m_iq_last,
    input  wire [5:0]    d_r,
    input  wire [5:0]    d_f,
    input  wire          fr_r,
    input  wire          fr_f
);
    localparam R = 8;
    localparam N = 4;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_modo2r;
    wire [5:0] n_d_r;
    wire [5:0] n_d_f;
    wire n_fr_r;
    wire n_fr_f;
    wire [31:0] n_m_axis_tdata;
    wire n_m_axis_tvalid;
    wire n_m_axis_tlast;
    wire n_m_axis_tready;
    wire [15:0] n_desborde;
    wire n_eng;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h49B00100;
    localparam [15:0] c_forma_valor = PAQ;
    reg  c_ctrl_modo2r;
    wire c_estado_eng;
    wire [15:0] c_desborde_valor;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_modo2r <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd2: begin   // CTRL
                        c_ctrl_modo2r <= (c_ctrl_modo2r & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            3'd1: rd_data = {16'd0, c_forma_valor};   // FORMA
            3'd2: rd_data = {31'd0, c_ctrl_modo2r};   // CTRL
            3'd3: rd_data = {31'd0, c_estado_eng};   // ESTADO
            3'd4: rd_data = {16'd0, c_desborde_valor};   // DESBORDE
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_modo2r = c_ctrl_modo2r;
    assign c_estado_eng = n_eng;
    assign c_desborde_valor = n_desborde;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida iq
    wire [31:0] e_iq = n_m_axis_tdata;
    wire [31:0] d_iq = e_iq;
    assign m_iq_valid = n_m_axis_tvalid;
    assign n_m_axis_tready = m_iq_ready;
    assign m_iq_data = d_iq;
    assign m_iq_last = n_m_axis_tlast;
    assign n_d_r = d_r;
    assign n_d_f = d_f;
    assign n_fr_r = fr_r;
    assign n_fr_f = fr_f;

    rx_axis #(.R(R), .N(N), .PAQ(PAQ)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .modo2r(n_modo2r),
        .d_r(n_d_r),
        .d_f(n_d_f),
        .fr_r(n_fr_r),
        .fr_f(n_fr_f),
        .m_axis_tdata(n_m_axis_tdata),
        .m_axis_tvalid(n_m_axis_tvalid),
        .m_axis_tlast(n_m_axis_tlast),
        .m_axis_tready(n_m_axis_tready),
        .desborde(n_desborde),
        .eng(n_eng)
    );
endmodule
