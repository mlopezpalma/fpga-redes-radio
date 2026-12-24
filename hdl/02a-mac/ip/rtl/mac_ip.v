// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 02a-mac: la IP «Multiplicador-acumulador de 16 × 16 bits» sin bus: registros, flujos e interrupción alrededor del
// núcleo mac. Los envoltorios mac_axi, mac_avalon y mac_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module mac_ip (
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
    input  wire          s_ab_valid,
    output wire          s_ab_ready,
    input  wire [31:0]   s_ab_data,
    input  wire          s_ab_user,
    output wire          m_acc_valid,
    input  wire          m_acc_ready,
    output wire [39:0]   m_acc_data
);
    localparam WA = 16;
    localparam WB = 16;
    localparam WACC = 40;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_en;
    wire n_clr;
    wire [15:0] n_a;
    wire [15:0] n_b;
    wire [39:0] n_acc;
    wire n_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h2A00100;
    localparam [7:0] c_forma_wa = WA;
    localparam [7:0] c_forma_wb = WB;
    localparam [7:0] c_forma_wacc = WACC;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_acc_ocupacion;
    wire f_acc_desborde;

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
            2'd1: rd_data = {8'd0, c_forma_wacc, c_forma_wb, c_forma_wa};   // FORMA
            2'd2: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_acc_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada ab
    assign s_ab_ready = credito_ab;
    assign n_en = s_ab_valid & s_ab_ready;
    assign n_a = s_ab_data[15:0];
    assign n_b = s_ab_data[31:16];
    assign n_clr = s_ab_user;
    // ---- flujo de salida acc
    wire signed [39:0] e_acc = n_acc;
    wire [39:0] d_acc = $signed(e_acc);
    wire [39:0] f_acc_din = {d_acc};
    wire [39:0] f_acc_dout;
    wire f_acc_llena, f_acc_vacia;
    assign f_acc_desborde = n_val & f_acc_llena;
    mac_fifo #(.W(40), .AW(4)) fifo_acc (
        .clk(clk), .rst(rst_nucleo), .push(n_val), .din(f_acc_din), .full(f_acc_llena),
        .pop(m_acc_ready), .dout(f_acc_dout), .empty(f_acc_vacia), .count(f_acc_ocupacion));
    assign m_acc_valid = ~f_acc_vacia;
    assign m_acc_data = f_acc_dout[39:0];
    // crédito: cada palabra aceptada en ab saldrá por acc; en camino + en el FIFO < 16
    reg  [5:0] vuelo_acc;
    assign credito_ab = ({1'b0, f_acc_ocupacion} + vuelo_acc) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_acc <= 6'd0;
        else vuelo_acc <= vuelo_acc + (s_ab_valid & s_ab_ready) - n_val;

    mac #(.WA(WA), .WB(WB), .WACC(WACC)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .en(n_en),
        .clr(n_clr),
        .a(n_a),
        .b(n_b),
        .acc(n_acc),
        .val(n_val)
    );
endmodule
