// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 36b-alineador: la IP «Alineador de comas 8b/10b» sin bus: registros, flujos e interrupción alrededor del
// núcleo alineador. Los envoltorios alineador_axi, alineador_avalon y alineador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module alineador_ip (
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
    output wire [9:0]    sal,
    output wire          coma
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [9:0] n_ent;
    wire [9:0] n_sal;
    wire n_coma;
    wire n_bloqueado;
    wire [3:0] n_desfase;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h36B00100;
    wire c_estado_bloqueado;
    wire [3:0] c_estado_desfase;
    wire rst_nucleo = rst;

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
            2'd1: rd_data = {24'd0, c_estado_desfase, 3'd0, c_estado_bloqueado};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_bloqueado = n_bloqueado;
    assign c_estado_desfase = n_desfase;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_ent_val = s_x_valid & s_x_ready;
    assign n_ent = s_x_data[9:0];
    assign sal = n_sal;
    assign coma = n_coma;

    alineador nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent(n_ent),
        .sal(n_sal),
        .coma(n_coma),
        .bloqueado(n_bloqueado),
        .desfase(n_desfase)
    );
endmodule
