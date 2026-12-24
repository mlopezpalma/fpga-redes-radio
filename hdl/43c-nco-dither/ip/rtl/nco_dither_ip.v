// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 43c-nco-dither: la IP «NCO de 32 bits con dither de fase» sin bus: registros, flujos e interrupción alrededor del
// núcleo nco_dither. Los envoltorios nco_dither_axi, nco_dither_avalon y nco_dither_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module nco_dither_ip (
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
    output wire [15:0]   seno,
    output wire [15:0]   coseno
);
    localparam N = 32;
    localparam P = 12;
    localparam A = 16;
    localparam D = 20;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [31:0] n_fcw;
    wire [15:0] n_seno;
    wire [15:0] n_coseno;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h43C00100;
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
    assign seno = n_seno;
    assign coseno = n_coseno;

    nco_dither #(.N(N), .P(P), .A(A), .D(D)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .fcw(n_fcw),
        .seno(n_seno),
        .coseno(n_coseno)
    );
endmodule
