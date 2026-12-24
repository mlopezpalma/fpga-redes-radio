// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 08a-suma-ventana-vhdl: la IP «Suma de ventana de 8 muestras (VHDL)» sin bus: registros, flujos e interrupción alrededor del
// núcleo suma_ventana. Los envoltorios suma_ventana_axi, suma_ventana_avalon y suma_ventana_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module suma_ventana_ip (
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
    localparam W = 12;
    localparam N = 8;
    localparam ARQ = 2;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [11:0] n_x;
    wire n_sal_val;
    wire [14:0] n_y;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h8A00100;
    localparam [7:0] c_forma_w = W;
    localparam [7:0] c_forma_n = N;
    localparam [1:0] c_forma_arq = ARQ;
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
            2'd0, 2'd1: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {14'd0, c_forma_arq, c_forma_n, c_forma_w};   // FORMA
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_ent_val = s_x_valid & s_x_ready;
    assign n_x = s_x_data[11:0];
    // ---- flujo de salida y
    wire signed [14:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_sal_val & f_y_llena;
    suma_ventana_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_sal_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    // crédito: cada palabra aceptada en x saldrá por y; en camino + en el FIFO < 16
    reg  [5:0] vuelo_y;
    assign credito_x = ({1'b0, f_y_ocupacion} + vuelo_y) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_y <= 6'd0;
        else vuelo_y <= vuelo_y + (s_x_valid & s_x_ready) - n_sal_val;

`ifdef IP_FUNCSIM
    suma_ventana nucleo (
`else
    suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) nucleo (
`endif
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .x(n_x),
        .sal_val(n_sal_val),
        .y(n_y)
    );
endmodule
