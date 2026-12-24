// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 20b-conmutador-axis: la IP «Conmutador AXI4-Stream de 4 a 2» sin bus: registros, flujos e interrupción alrededor del
// núcleo conmutador. Los envoltorios conmutador_axi, conmutador_avalon y conmutador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module conmutador_ip (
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
    input  wire          s_x0_valid,
    output wire          s_x0_ready,
    input  wire [15:0]   s_x0_data,
    input  wire          s_x0_last,
    input  wire          s_x0_user,
    input  wire          s_x1_valid,
    output wire          s_x1_ready,
    input  wire [15:0]   s_x1_data,
    input  wire          s_x1_last,
    input  wire          s_x1_user,
    input  wire          s_x2_valid,
    output wire          s_x2_ready,
    input  wire [15:0]   s_x2_data,
    input  wire          s_x2_last,
    input  wire          s_x2_user,
    input  wire          s_x3_valid,
    output wire          s_x3_ready,
    input  wire [15:0]   s_x3_data,
    input  wire          s_x3_last,
    input  wire          s_x3_user,
    output wire          m_y0_valid,
    input  wire          m_y0_ready,
    output wire [15:0]   m_y0_data,
    output wire          m_y0_last,
    output wire [1:0]    m_y0_user,
    output wire          m_y1_valid,
    input  wire          m_y1_ready,
    output wire [15:0]   m_y1_data,
    output wire          m_y1_last,
    output wire [1:0]    m_y1_user
);
    localparam M = 4;
    localparam S = 2;
    localparam DW = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_compartido;
    wire n_fija;
    wire [63:0] n_s_tdata;
    wire [3:0] n_s_tdest;
    wire [3:0] n_s_tlast;
    wire [3:0] n_s_tvalid;
    wire [3:0] n_s_tready;
    wire [31:0] n_m_tdata;
    wire [3:0] n_m_tid;
    wire [1:0] n_m_tlast;
    wire [1:0] n_m_tvalid;
    wire [1:0] n_m_tready;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h20B00100;
    reg  c_ctrl_compartido;
    reg  c_ctrl_fija;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_compartido <= 1'd0;
            c_ctrl_fija <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_compartido <= (c_ctrl_compartido & ~m[0]) | wm[0];
                        c_ctrl_fija <= (c_ctrl_fija & ~m[1]) | wm[1];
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
            2'd1: rd_data = {30'd0, c_ctrl_fija, c_ctrl_compartido};   // CTRL
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_compartido = c_ctrl_compartido;
    assign n_fija = c_ctrl_fija;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x0
    assign n_s_tvalid[0] = s_x0_valid & 1'b1;
    assign s_x0_ready = n_s_tready[0] & 1'b1;
    assign n_s_tdata[15:0] = s_x0_data[15:0];
    assign n_s_tlast[0] = s_x0_last;
    assign n_s_tdest[0] = s_x0_user;
    // ---- flujo de entrada x1
    assign n_s_tvalid[1] = s_x1_valid & 1'b1;
    assign s_x1_ready = n_s_tready[1] & 1'b1;
    assign n_s_tdata[31:16] = s_x1_data[15:0];
    assign n_s_tlast[1] = s_x1_last;
    assign n_s_tdest[1] = s_x1_user;
    // ---- flujo de entrada x2
    assign n_s_tvalid[2] = s_x2_valid & 1'b1;
    assign s_x2_ready = n_s_tready[2] & 1'b1;
    assign n_s_tdata[47:32] = s_x2_data[15:0];
    assign n_s_tlast[2] = s_x2_last;
    assign n_s_tdest[2] = s_x2_user;
    // ---- flujo de entrada x3
    assign n_s_tvalid[3] = s_x3_valid & 1'b1;
    assign s_x3_ready = n_s_tready[3] & 1'b1;
    assign n_s_tdata[63:48] = s_x3_data[15:0];
    assign n_s_tlast[3] = s_x3_last;
    assign n_s_tdest[3] = s_x3_user;
    // ---- flujo de salida y0
    wire [15:0] e_y0 = n_m_tdata[15:0];
    wire [15:0] d_y0 = e_y0;
    assign m_y0_valid = n_m_tvalid[0];
    assign n_m_tready[0] = m_y0_ready;
    assign m_y0_data = d_y0;
    assign m_y0_last = n_m_tlast[0];
    assign m_y0_user = n_m_tid[1:0];
    // ---- flujo de salida y1
    wire [15:0] e_y1 = n_m_tdata[31:16];
    wire [15:0] d_y1 = e_y1;
    assign m_y1_valid = n_m_tvalid[1];
    assign n_m_tready[1] = m_y1_ready;
    assign m_y1_data = d_y1;
    assign m_y1_last = n_m_tlast[1];
    assign m_y1_user = n_m_tid[3:2];

    conmutador #(.M(M), .S(S), .DW(DW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .compartido(n_compartido),
        .fija(n_fija),
        .s_tdata(n_s_tdata),
        .s_tdest(n_s_tdest),
        .s_tlast(n_s_tlast),
        .s_tvalid(n_s_tvalid),
        .s_tready(n_s_tready),
        .m_tdata(n_m_tdata),
        .m_tid(n_m_tid),
        .m_tlast(n_m_tlast),
        .m_tvalid(n_m_tvalid),
        .m_tready(n_m_tready)
    );
endmodule
