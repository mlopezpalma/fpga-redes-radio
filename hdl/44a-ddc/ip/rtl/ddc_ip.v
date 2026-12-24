// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 44a-ddc: la IP «Receptor digital DDC» sin bus: registros, flujos e interrupción alrededor del
// núcleo ddc. Los envoltorios ddc_axi, ddc_avalon y ddc_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module ddc_ip (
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
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [39:0]   m_y_data,
    input  wire [11:0]   x
);
    localparam WX = 12;
    localparam WM = 18;
    localparam R = 16;
    localparam NC = 4;
    localparam NF = 21;
    localparam WA = 36;
    localparam COEF = "ddc_comp.hex";
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [31:0] n_fcw;
    wire [11:0] n_x;
    wire [17:0] n_y_i;
    wire [17:0] n_y_q;
    wire n_y_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h44A00100;
    reg  [31:0] c_fcw_valor;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_y_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_fcw_valor <= 32'd1073741824;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // FCW
                        c_fcw_valor <= (c_fcw_valor & ~m[31:0]) | wm[31:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[8] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = c_fcw_valor;   // FCW
            2'd2: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_fcw = c_fcw_valor;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida y
    wire [35:0] e_y = {n_y_q, n_y_i};
    wire [39:0] d_y = e_y;
    wire [39:0] f_y_din = {d_y};
    wire [39:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_y_val & f_y_llena;
    ddc_fifo #(.W(40), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_y_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[39:0];
    assign n_x = x;

    ddc #(.WX(WX), .WM(WM), .R(R), .NC(NC), .NF(NF), .WA(WA), .COEF(COEF)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .fcw(n_fcw),
        .x(n_x),
        .y_i(n_y_i),
        .y_q(n_y_q),
        .y_val(n_y_val)
    );
endmodule
