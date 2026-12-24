// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 31b-karplus: la IP «Cuerda de Karplus-Strong» sin bus: registros, flujos e interrupción alrededor del
// núcleo karplus. Los envoltorios karplus_axi, karplus_avalon y karplus_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module karplus_ip (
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
    input  wire          s_tic_valid,
    output wire          s_tic_ready,
    input  wire [7:0]    s_tic_data,
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data
);
    localparam W = 16;
    localparam AW = 10;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire n_pulsa;
    wire [9:0] n_d;
    wire [15:0] n_g;
    wire n_val_sal;
    wire [15:0] n_y;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h31B00100;
    reg  [9:0] c_periodo_valor;
    reg  [15:0] c_amort_valor;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_periodo_valor <= 10'd100;
            c_amort_valor <= 16'd65000;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // PERIODO
                        c_periodo_valor <= (c_periodo_valor & ~m[9:0]) | wm[9:0];
                    end
                    2'd2: begin   // AMORT
                        c_amort_valor <= (c_amort_valor & ~m[15:0]) | wm[15:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2, 2'd3: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {22'd0, c_periodo_valor};   // PERIODO
            2'd2: rd_data = {16'd0, c_amort_valor};   // AMORT
            2'd3: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_d = c_periodo_valor;
    assign n_g = c_amort_valor;
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada tic
    reg [1:0] espera_tic;
    wire libre_tic = (espera_tic == 2'd0);
    always @(posedge clk)
        if (rst_nucleo) espera_tic <= 2'd0;
        else if (s_tic_valid & s_tic_ready) espera_tic <= 2'd2;
        else if (!libre_tic) espera_tic <= espera_tic - 2'd1;
    assign s_tic_ready = credito_tic & libre_tic;
    assign n_val_ent = s_tic_valid & s_tic_ready;
    assign n_pulsa = s_tic_data[0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_val_sal & f_y_llena;
    karplus_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // crédito: cada palabra aceptada en tic saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_tic = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_tic_valid & s_tic_ready) - n_val_sal;

    karplus #(.W(W), .AW(AW)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .pulsa(n_pulsa),
        .d(n_d),
        .g(n_g),
        .val_sal(n_val_sal),
        .y(n_y)
    );
endmodule
