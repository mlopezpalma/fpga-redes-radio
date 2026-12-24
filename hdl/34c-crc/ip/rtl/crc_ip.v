// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 34c-crc: la IP «CRC-32 paralelo» sin bus: registros, flujos e interrupción alrededor del
// núcleo crc_paralelo. Los envoltorios crc_axi, crc_avalon y crc_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module crc_ip (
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
    input  wire [7:0]    s_x_data
);
    localparam W = 32;
    localparam D = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_inicio;
    wire [7:0] n_dato;
    wire n_dato_val;
    wire [31:0] n_crc;
    wire n_residuo_ok;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h34C00100;
    reg  c_ctrl_inicio;
    wire [31:0] c_crc_valor;
    wire c_estado_residuo_ok;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_inicio <= 1'd0;
        end else begin
            c_ctrl_inicio <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_inicio <= wm[0];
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
            2'd1: rd_data = {31'd0, 1'd0};   // CTRL
            2'd2: rd_data = c_crc_valor;   // CRC
            2'd3: rd_data = {31'd0, c_estado_residuo_ok};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_inicio = c_ctrl_inicio;
    assign c_crc_valor = n_crc;
    assign c_estado_residuo_ok = n_residuo_ok;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_dato_val = s_x_valid & s_x_ready;
    assign n_dato = s_x_data[7:0];

    crc_paralelo #(.W(W), .D(D)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .inicio(n_inicio),
        .dato(n_dato),
        .dato_val(n_dato_val),
        .crc(n_crc),
        .residuo_ok(n_residuo_ok)
    );
endmodule
