// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 06a-barrido: la IP «Barrido de LED con pausa» sin bus: registros, flujos e interrupción alrededor del
// núcleo barrido. Los envoltorios barrido_axi, barrido_avalon y barrido_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module barrido_ip #(
    parameter DIV = 2700000,
    parameter M = 20
) (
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
    input  wire          boton,
    output wire [5:0]    led
);
    localparam N_LED = 6;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_boton;
    wire [5:0] n_led;
    wire n_pausa;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h6A00100;
    reg  c_ctrl_en;
    wire [5:0] c_estado_led;
    wire c_estado_pausa;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                    end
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
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = {23'd0, c_estado_pausa, 2'd0, c_estado_led};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_led = n_led;
    assign c_estado_pausa = n_pausa;
    assign n_rst = rst_nucleo;
    assign n_boton = boton;
    assign led = n_led;

    barrido #(.N_LED(N_LED), .DIV(DIV), .M(M)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .boton(n_boton),
        .led(n_led),
        .pausa(n_pausa)
    );
endmodule
