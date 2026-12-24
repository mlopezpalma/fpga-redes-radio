// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 42a-mezclador-iq: la IP «Mezclador IQ con oscilador local» sin bus: registros, flujos e interrupción alrededor del
// núcleo mezclador_iq. Los envoltorios mezclador_iq_axi, mezclador_iq_avalon y mezclador_iq_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module mezclador_iq_ip (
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
    input  wire [11:0]   x,
    output wire [12:0]   i,
    output wire [12:0]   q
);
    localparam W = 12;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [31:0] n_fcw;
    wire [11:0] n_x;
    wire [12:0] n_i;
    wire [12:0] n_q;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h42A00100;
    reg  c_ctrl_en;
    reg  [31:0] c_fcw_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_fcw_valor <= 32'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                    end
                    2'd2: begin   // FCW
                        c_fcw_valor <= (c_fcw_valor & ~m[31:0]) | wm[31:0];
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
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = c_fcw_valor;   // FCW
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_fcw = c_fcw_valor;
    assign n_rst = rst_nucleo;
    assign n_x = x;
    assign i = n_i;
    assign q = n_q;

    mezclador_iq #(.W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .fcw(n_fcw),
        .x(n_x),
        .i(n_i),
        .q(n_q)
    );
endmodule
