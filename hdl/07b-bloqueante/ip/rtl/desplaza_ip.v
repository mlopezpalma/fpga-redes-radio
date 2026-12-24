// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 07b-bloqueante: la IP «Retardo de tres ciclos» sin bus: registros, flujos e interrupción alrededor del
// núcleo desplaza. Los envoltorios desplaza_axi, desplaza_avalon y desplaza_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module desplaza_ip (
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
    output wire [7:0]    y
);
    localparam W = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [7:0] n_x;
    wire [7:0] n_y;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h7B00100;
    reg  c_ctrl_en;
    reg  [7:0] c_x_valor;
    wire [7:0] c_y_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_x_valor <= 8'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                    end
                    2'd2: begin   // X
                        c_x_valor <= (c_x_valor & ~m[7:0]) | wm[7:0];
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
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = {24'd0, c_x_valor};   // X
            2'd3: rd_data = {24'd0, c_y_valor};   // Y
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_x = c_x_valor;
    assign c_y_valor = n_y;
    assign n_rst = rst_nucleo;
    assign y = n_y;

    desplaza #(.W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .y(n_y)
    );
endmodule
