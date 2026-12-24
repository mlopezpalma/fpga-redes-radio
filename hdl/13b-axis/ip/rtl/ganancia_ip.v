// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 13b-axis: la IP «Ganancia AXI4-Stream con saturación» sin bus: registros, flujos e interrupción alrededor del
// núcleo axis_ganancia. Los envoltorios ganancia_axi, ganancia_avalon y ganancia_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module ganancia_ip #(
    parameter MODO = 2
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [15:0]   s_x_data,
    input  wire          s_x_last,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          m_y_last
);
    localparam W = 16;
    localparam SH = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_ganancia;
    wire [15:0] n_s_axis_tdata;
    wire n_s_axis_tlast;
    wire n_s_axis_tvalid;
    wire n_s_axis_tready;
    wire [15:0] n_m_axis_tdata;
    wire n_m_axis_tlast;
    wire n_m_axis_tvalid;
    wire n_m_axis_tready;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h13B00100;
    reg  [15:0] c_ganancia_valor;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ganancia_valor <= 16'd256;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // GANANCIA
                        c_ganancia_valor <= (c_ganancia_valor & ~m[15:0]) | wm[15:0];
                    end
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
            2'd1: rd_data = {16'd0, c_ganancia_valor};   // GANANCIA
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_ganancia = c_ganancia_valor;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = (n_s_axis_tready);
    assign n_s_axis_tvalid = s_x_valid & s_x_ready;
    assign n_s_axis_tdata = s_x_data[15:0];
    assign n_s_axis_tlast = s_x_last;
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_m_axis_tdata;
    wire [15:0] d_y = $signed(e_y);
    assign m_y_valid = n_m_axis_tvalid;
    assign n_m_axis_tready = m_y_ready;
    assign m_y_data = d_y;
    assign m_y_last = n_m_axis_tlast;

    axis_ganancia #(.W(W), .SH(SH), .MODO(MODO)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .ganancia(n_ganancia),
        .s_axis_tdata(n_s_axis_tdata),
        .s_axis_tlast(n_s_axis_tlast),
        .s_axis_tvalid(n_s_axis_tvalid),
        .s_axis_tready(n_s_axis_tready),
        .m_axis_tdata(n_m_axis_tdata),
        .m_axis_tlast(n_m_axis_tlast),
        .m_axis_tvalid(n_m_axis_tvalid),
        .m_axis_tready(n_m_axis_tready)
    );
endmodule
