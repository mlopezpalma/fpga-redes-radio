// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 18a-integrador: la IP «Integrador con saturación simétrica» sin bus: registros, flujos e interrupción alrededor del
// núcleo integrador. Los envoltorios integrador_axi, integrador_avalon y integrador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module integrador_ip (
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
    output wire          irq
);
    localparam W = 16;
    localparam A = 20;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_x;
    wire n_x_val;
    wire n_resta;
    wire [19:0] n_y;
    wire n_sat;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h18A00100;
    reg  c_ctrl_en;
    reg  c_ctrl_resta;
    reg  c_ctrl_irq_en;
    wire c_estado_sat;
    reg  c_estado_saturo;
    wire [19:0] c_acum_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_saturo = n_sat;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd1;
            c_ctrl_resta <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_saturo <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_resta <= (c_ctrl_resta & ~m[1]) | wm[1];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[2]) | wm[2];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_saturo <= (c_estado_saturo & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_saturo;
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
            2'd1: rd_data = {29'd0, c_ctrl_irq_en, c_ctrl_resta, c_ctrl_en};   // CTRL
            2'd2: rd_data = {30'd0, c_estado_saturo, c_estado_sat};   // ESTADO
            2'd3: rd_data = {12'd0, c_acum_valor};   // ACUM
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_resta = c_ctrl_resta;
    assign c_estado_sat = n_sat;
    assign c_acum_valor = n_y;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_x_val = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    assign irq = (c_estado_saturo & c_ctrl_irq_en);

    integrador #(.W(W), .A(A)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .x_val(n_x_val),
        .resta(n_resta),
        .y(n_y),
        .sat(n_sat)
    );
endmodule
