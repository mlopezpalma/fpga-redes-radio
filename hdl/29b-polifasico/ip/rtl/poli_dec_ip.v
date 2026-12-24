// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 29b-polifasico: la IP «FIR polifásico diezmador por 2» sin bus: registros, flujos e interrupción alrededor del
// núcleo poli_dec. Los envoltorios poli_dec_axi, poli_dec_avalon y poli_dec_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module poli_dec_ip (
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
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data
);
    localparam N = 40;
    localparam D = 2;
    localparam WX = 16;
    localparam WC = 18;
    localparam FRAC = 17;
    localparam WA = 35;
    localparam WO = 16;
    localparam COEF = "poli_coef.hex";
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_x;
    wire n_x_val;
    wire [15:0] n_y;
    wire n_y_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h29B00100;
    localparam [7:0] c_forma_tomas = N;
    localparam [3:0] c_forma_d = D;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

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
            2'd1: rd_data = {20'd0, c_forma_d, c_forma_tomas};   // FORMA
            2'd2: rd_data = {27'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_x_val = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_y_val & f_y_llena;
    poli_dec_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_y_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // crédito: cada 2 palabras aceptadas en x dan 1 en y; en camino + en el FIFO + las que da la siguiente ≤ 16
    reg  [5:0] vuelo_y;
    reg  [2:0] fase_y;
    wire [3:0] suma_y = fase_y + 4'd1;
    wire [3:0] k_y = suma_y / 4'd2;
    wire entra_y = s_x_valid & s_x_ready;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y + 6'd1) <= 6'd16;
    always @(posedge clk)
        if (rst_nucleo) begin
            vuelo_y <= 6'd0;
            fase_y <= 3'd0;
        end else begin
            vuelo_y <= vuelo_y + (entra_y ? k_y : 4'd0) - n_y_val;
            if (entra_y) fase_y <= suma_y - k_y * 4'd2;
        end

    poli_dec #(.N(N), .D(D), .WX(WX), .WC(WC), .FRAC(FRAC), .WA(WA), .WO(WO), .COEF(COEF)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .x_val(n_x_val),
        .y(n_y),
        .y_val(n_y_val)
    );
endmodule
