// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 47b-gardner: la IP «Recuperación de reloj de Gardner» sin bus: registros, flujos e interrupción alrededor del
// núcleo gardner. Los envoltorios gardner_axi, gardner_avalon y gardner_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module gardner_ip (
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
    output wire          m_s_valid,
    input  wire          m_s_ready,
    output wire [15:0]   m_s_data,
    input  wire [11:0]   ent
);
    localparam W = 12;
    localparam F = 16;
    localparam MU = 12;
    localparam GP = 11;
    localparam GI = 18;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [11:0] n_ent;
    wire [14:0] n_sal;
    wire n_sal_val;
    wire [31:0] n_err;
    wire [15:0] n_paso;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h47B00100;
    wire [31:0] c_err_valor;
    wire [15:0] c_paso_valor;
    wire [6:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [6:0] f_s_ocupacion;
    wire f_s_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_s_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd3) ? wm[8] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = c_err_valor;   // ERR
            2'd2: rd_data = {16'd0, c_paso_valor};   // PASO
            2'd3: rd_data = {23'd0, c_estado_desb, 1'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_err_valor = n_err;
    assign c_paso_valor = n_paso;
    assign c_estado_ocupacion = f_s_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida s
    wire signed [14:0] e_s = n_sal;
    wire [15:0] d_s = $signed(e_s);
    wire [15:0] f_s_din = {d_s};
    wire [15:0] f_s_dout;
    wire f_s_llena, f_s_vacia;
    assign f_s_desborde = n_sal_val & f_s_llena;
    gardner_fifo #(.W(16), .AW(6)) fifo_s (
        .clk(clk), .rst(rst_nucleo), .push(n_sal_val), .din(f_s_din), .full(f_s_llena),
        .pop(m_s_ready), .dout(f_s_dout), .empty(f_s_vacia), .count(f_s_ocupacion));
    assign m_s_valid = ~f_s_vacia;
    assign m_s_data = f_s_dout[15:0];
    assign n_ent = ent;

    gardner #(.W(W), .F(F), .MU(MU), .GP(GP), .GI(GI)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent(n_ent),
        .sal(n_sal),
        .sal_val(n_sal_val),
        .err(n_err),
        .paso(n_paso)
    );
endmodule
