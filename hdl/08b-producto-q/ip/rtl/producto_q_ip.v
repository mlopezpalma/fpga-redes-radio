// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 08b-producto-q: la IP «Producto Q1.15 con redondeo a par y saturación» sin bus: registros, flujos e interrupción alrededor del
// núcleo producto_q. Los envoltorios producto_q_axi, producto_q_avalon y producto_q_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module producto_q_ip (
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
    output wire [15:0]   y
);
    localparam W = 16;
    localparam F = 15;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_a;
    wire [15:0] n_b;
    wire [15:0] n_y;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h8B00100;
    reg  c_ctrl_en;
    localparam [7:0] c_forma_w = W;
    localparam [7:0] c_forma_f = F;
    reg  [15:0] c_a_valor;
    reg  [15:0] c_b_valor;
    wire [15:0] c_y_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_a_valor <= 16'd0;
            c_b_valor <= 16'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                    end
                    3'd3: begin   // A
                        c_a_valor <= (c_a_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd4: begin   // B
                        c_b_valor <= (c_b_valor & ~m[15:0]) | wm[15:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            3'd2: rd_data = {16'd0, c_forma_f, c_forma_w};   // FORMA
            3'd3: rd_data = {16'd0, c_a_valor};   // A
            3'd4: rd_data = {16'd0, c_b_valor};   // B
            3'd5: rd_data = {16'd0, c_y_valor};   // Y
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_a = c_a_valor;
    assign n_b = c_b_valor;
    assign c_y_valor = n_y;
    assign n_rst = rst_nucleo;
    assign y = n_y;

    producto_q #(.W(W), .F(F)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .a(n_a),
        .b(n_b),
        .y(n_y)
    );
endmodule
