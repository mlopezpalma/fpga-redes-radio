// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 15a-histograma: la IP «Histograma de 1024 casillas» sin bus: registros, flujos e interrupción alrededor del
// núcleo histograma. Los envoltorios histograma_axi, histograma_avalon y histograma_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module histograma_ip (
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
    input  wire [15:0]   s_x_data
);
    localparam B = 10;
    localparam W = 18;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val;
    wire [9:0] n_dato;
    wire n_lee;
    wire [9:0] n_dir;
    wire [17:0] n_cuenta;
    wire n_val_cuenta;
    wire n_listo;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h15A00100;
    reg  c_ctrl_en;
    wire c_estado_listo;
    localparam [15:0] c_casillas_valor = 1 << B;
    reg  [9:0] c_dir_valor;
    wire [17:0] c_cuenta_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd1;
            c_dir_valor <= 10'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                    end
                    3'd4: begin   // DIR
                        c_dir_valor <= (c_dir_valor & ~m[9:0]) | wm[9:0];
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
            3'd2: rd_data = {31'd0, c_estado_listo};   // ESTADO
            3'd3: rd_data = {16'd0, c_casillas_valor};   // CASILLAS
            3'd4: rd_data = {22'd0, c_dir_valor};   // DIR
            3'd5: rd_data = {14'd0, c_cuenta_valor};   // CUENTA
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_listo = n_listo;
    assign n_dir = c_dir_valor;
    assign c_cuenta_valor = n_cuenta;
    assign n_lee = 1'd0;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = (n_listo);
    assign n_val = s_x_valid & s_x_ready;
    assign n_dato = s_x_data[9:0];

    histograma #(.B(B), .W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val(n_val),
        .dato(n_dato),
        .lee(n_lee),
        .dir(n_dir),
        .cuenta(n_cuenta),
        .val_cuenta(n_val_cuenta),
        .listo(n_listo)
    );
endmodule
