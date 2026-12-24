// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 24a-sdram: la IP «Controlador de SDRAM SDR de 32 bits» sin bus: registros, flujos e interrupción alrededor del
// núcleo sdram_ctrl. Los envoltorios sdram_axi, sdram_avalon y sdram_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module sdram_ip #(
    parameter CL = 2,
    parameter TRCD = 2,
    parameter TRP = 2,
    parameter TRAS = 5,
    parameter TRC = 6,
    parameter TRRD = 2,
    parameter TWR = 2,
    parameter TRFC = 6,
    parameter TMRD = 2,
    parameter TREFI = 1560,
    parameter TINIT = 20000,
    parameter ABIERTA = 1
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
    input  wire          s_pet_valid,
    output wire          s_pet_ready,
    input  wire [63:0]   s_pet_data,
    output wire          m_lec_valid,
    input  wire          m_lec_ready,
    output wire [31:0]   m_lec_data,
    output wire          irq,
    output wire          sd_cs_n,
    output wire          sd_ras_n,
    output wire          sd_cas_n,
    output wire          sd_we_n,
    output wire [1:0]    sd_ba,
    output wire [10:0]   sd_a,
    output wire [3:0]    sd_dqm,
    output wire [31:0]   sd_dq_o,
    output wire          sd_dq_oe,
    input  wire [31:0]   sd_dq_i
);
    localparam DW = 32;
    localparam BW = 2;
    localparam RW = 11;
    localparam CW = 8;
    localparam AW = 11;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_pet_val;
    wire n_pet_listo;
    wire n_pet_esc;
    wire [20:0] n_pet_dir;
    wire [31:0] n_pet_dato;
    wire [3:0] n_pet_mas;
    wire n_lec_val;
    wire [31:0] n_lec_dato;
    wire n_iniciada;
    wire n_sd_cs_n;
    wire n_sd_ras_n;
    wire n_sd_cas_n;
    wire n_sd_we_n;
    wire [1:0] n_sd_ba;
    wire [10:0] n_sd_a;
    wire [3:0] n_sd_dqm;
    wire [31:0] n_sd_dq_o;
    wire n_sd_dq_oe;
    wire [31:0] n_sd_dq_i;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h24A00100;
    wire c_estado_iniciada;
    reg  c_estado_desb;
    wire [6:0] c_estado_ocupacion;
    wire rst_nucleo = rst;
    wire [6:0] f_lec_ocupacion;
    wire f_lec_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_lec_desborde;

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
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd1) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {17'd0, c_estado_ocupacion, 6'd0, c_estado_desb, c_estado_iniciada};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_iniciada = n_iniciada;
    assign c_estado_ocupacion = f_lec_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada pet
    assign s_pet_ready = (n_pet_listo);
    assign n_pet_val = s_pet_valid & s_pet_ready;
    assign n_pet_dato = s_pet_data[31:0];
    assign n_pet_dir = s_pet_data[52:32];
    assign n_pet_mas = s_pet_data[56:53];
    assign n_pet_esc = s_pet_data[57];
    // ---- flujo de salida lec
    wire [31:0] e_lec = n_lec_dato;
    wire [31:0] d_lec = e_lec;
    wire [31:0] f_lec_din = {d_lec};
    wire [31:0] f_lec_dout;
    wire f_lec_llena, f_lec_vacia;
    assign f_lec_desborde = n_lec_val & f_lec_llena;
    sdram_fifo #(.W(32), .AW(6)) fifo_lec (
        .clk(clk), .rst(rst_nucleo), .push(n_lec_val), .din(f_lec_din), .full(f_lec_llena),
        .pop(m_lec_ready), .dout(f_lec_dout), .empty(f_lec_vacia), .count(f_lec_ocupacion));
    assign m_lec_valid = ~f_lec_vacia;
    assign m_lec_data = f_lec_dout[31:0];
    assign irq = (c_estado_desb);
    assign sd_cs_n = n_sd_cs_n;
    assign sd_ras_n = n_sd_ras_n;
    assign sd_cas_n = n_sd_cas_n;
    assign sd_we_n = n_sd_we_n;
    assign sd_ba = n_sd_ba;
    assign sd_a = n_sd_a;
    assign sd_dqm = n_sd_dqm;
    assign sd_dq_o = n_sd_dq_o;
    assign sd_dq_oe = n_sd_dq_oe;
    assign n_sd_dq_i = sd_dq_i;

    sdram_ctrl #(.DW(DW), .BW(BW), .RW(RW), .CW(CW), .AW(AW), .CL(CL), .TRCD(TRCD), .TRP(TRP), .TRAS(TRAS), .TRC(TRC), .TRRD(TRRD), .TWR(TWR), .TRFC(TRFC), .TMRD(TMRD), .TREFI(TREFI), .TINIT(TINIT), .ABIERTA(ABIERTA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .pet_val(n_pet_val),
        .pet_listo(n_pet_listo),
        .pet_esc(n_pet_esc),
        .pet_dir(n_pet_dir),
        .pet_dato(n_pet_dato),
        .pet_mas(n_pet_mas),
        .lec_val(n_lec_val),
        .lec_dato(n_lec_dato),
        .iniciada(n_iniciada),
        .sd_cs_n(n_sd_cs_n),
        .sd_ras_n(n_sd_ras_n),
        .sd_cas_n(n_sd_cas_n),
        .sd_we_n(n_sd_we_n),
        .sd_ba(n_sd_ba),
        .sd_a(n_sd_a),
        .sd_dqm(n_sd_dqm),
        .sd_dq_o(n_sd_dq_o),
        .sd_dq_oe(n_sd_dq_oe),
        .sd_dq_i(n_sd_dq_i)
    );
endmodule
