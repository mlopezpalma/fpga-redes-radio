// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 36c-prbs: la IP «Generador y comprobador PRBS7» sin bus: registros, flujos e interrupción alrededor del
// núcleo prbs. Los envoltorios prbs_axi, prbs_avalon y prbs_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module prbs_ip (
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
    input  wire          s_chk_valid,
    output wire          s_chk_ready,
    input  wire [15:0]   s_chk_data,
    output wire [9:0]    gen,
    output wire [9:0]    err_pal
);
    localparam N = 7;
    localparam T = 6;
    localparam W = 10;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_gen_en;
    wire n_inyecta;
    wire [9:0] n_gen;
    wire n_chk_val;
    wire [9:0] n_chk;
    wire [9:0] n_err_pal;
    wire [31:0] n_errores;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h36C00100;
    reg  c_ctrl_en;
    reg  c_ctrl_inyecta;
    wire [31:0] c_errores_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_inyecta <= 1'd0;
        end else begin
            c_ctrl_inyecta <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_inyecta <= wm[1];
                    end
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
            2'd1: rd_data = {30'd0, 1'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = c_errores_valor;   // ERRORES
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_inyecta = c_ctrl_inyecta;
    assign c_errores_valor = n_errores;
    assign n_gen_en = 1'd1;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada chk
    assign s_chk_ready = 1'b1;
    assign n_chk_val = s_chk_valid & s_chk_ready;
    assign n_chk = s_chk_data[9:0];
    assign gen = n_gen;
    assign err_pal = n_err_pal;

    prbs #(.N(N), .T(T), .W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .gen_en(n_gen_en),
        .inyecta(n_inyecta),
        .gen(n_gen),
        .chk_val(n_chk_val),
        .chk(n_chk),
        .err_pal(n_err_pal),
        .errores(n_errores)
    );
endmodule
