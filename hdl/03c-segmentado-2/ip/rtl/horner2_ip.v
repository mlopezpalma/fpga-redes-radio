// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 03c-segmentado-2: la IP «Polinomio de grado 4 por Horner (2 segmentos)» sin bus: registros, flujos e interrupción alrededor del
// núcleo horner. Los envoltorios horner2_axi, horner2_avalon y horner2_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module horner2_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [15:0]   s_x_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data
);
    localparam W = 16;
    localparam F = 15;
    localparam ETAPAS = 2;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_x;
    wire [15:0] n_c0;
    wire [15:0] n_c1;
    wire [15:0] n_c2;
    wire [15:0] n_c3;
    wire [15:0] n_c4;
    wire n_val_sal;
    wire [15:0] n_y;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h3C00100;
    localparam [3:0] c_forma_etapas = ETAPAS;
    localparam [4:0] c_forma_f = F;
    reg  [15:0] c_c0_valor;
    reg  [15:0] c_c1_valor;
    reg  [15:0] c_c2_valor;
    reg  [15:0] c_c3_valor;
    reg  [15:0] c_c4_valor;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_c0_valor <= 16'd0;
            c_c1_valor <= 16'd0;
            c_c2_valor <= 16'd0;
            c_c3_valor <= 16'd0;
            c_c4_valor <= 16'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd2: begin   // C0
                        c_c0_valor <= (c_c0_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd3: begin   // C1
                        c_c1_valor <= (c_c1_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd4: begin   // C2
                        c_c2_valor <= (c_c2_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd5: begin   // C3
                        c_c3_valor <= (c_c3_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd6: begin   // C4
                        c_c4_valor <= (c_c4_valor & ~m[15:0]) | wm[15:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5, 3'd6, 3'd7: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {23'd0, c_forma_f, c_forma_etapas};   // FORMA
            3'd2: rd_data = {16'd0, c_c0_valor};   // C0
            3'd3: rd_data = {16'd0, c_c1_valor};   // C1
            3'd4: rd_data = {16'd0, c_c2_valor};   // C2
            3'd5: rd_data = {16'd0, c_c3_valor};   // C3
            3'd6: rd_data = {16'd0, c_c4_valor};   // C4
            3'd7: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_c0 = c_c0_valor;
    assign n_c1 = c_c1_valor;
    assign n_c2 = c_c2_valor;
    assign n_c3 = c_c3_valor;
    assign n_c4 = c_c4_valor;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_val_ent = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_sal & f_y_llena;
    horner2_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_val_sal;

    horner #(.W(W), .F(F), .ETAPAS(ETAPAS)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .x(n_x),
        .c0(n_c0),
        .c1(n_c1),
        .c2(n_c2),
        .c3(n_c3),
        .c4(n_c4),
        .val_sal(n_val_sal),
        .y(n_y)
    );
endmodule
