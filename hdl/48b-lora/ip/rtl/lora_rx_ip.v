// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 48b-lora: la IP «Demodulador LoRa SF7» sin bus: registros, flujos e interrupción alrededor del
// núcleo lora_rx. Los envoltorios lora_rx_axi, lora_rx_avalon y lora_rx_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module lora_rx_ip (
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
    input  wire [31:0]   s_x_data,
    output wire          m_sim_valid,
    input  wire          m_sim_ready,
    output wire [39:0]   m_sim_data
);
    localparam SF = 7;
    localparam TABLA = "chirp_sf7.hex";
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [15:0] n_ent_re;
    wire [15:0] n_ent_im;
    wire n_sim_val;
    wire [6:0] n_sim;
    wire [32:0] n_pico;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h48B00100;
    localparam [7:0] c_sf_valor = SF;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_sim_ocupacion;
    wire f_sim_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_sim_desborde;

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
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[8] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {24'd0, c_sf_valor};   // SF
            2'd2: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_sim_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = credito_x;
    assign n_ent_val = s_x_valid & s_x_ready;
    assign n_ent_re = s_x_data[15:0];
    assign n_ent_im = s_x_data[31:16];
    // ---- flujo de salida sim
    wire [39:0] e_sim = {n_pico, n_sim};
    wire [39:0] d_sim = e_sim;
    wire [39:0] f_sim_din = {d_sim};
    wire [39:0] f_sim_dout;
    wire f_sim_llena, f_sim_vacia;
    assign f_sim_desborde = n_sim_val & f_sim_llena;
    lora_rx_fifo #(.W(40), .AW(4)) fifo_sim (
        .clk(clk), .rst(rst_nucleo), .push(n_sim_val), .din(f_sim_din), .full(f_sim_llena),
        .pop(m_sim_ready), .dout(f_sim_dout), .empty(f_sim_vacia), .count(f_sim_ocupacion));
    assign m_sim_valid = ~f_sim_vacia;
    assign m_sim_data = f_sim_dout[39:0];
    // crédito: cada 128 palabras aceptadas en x dan 1 en sim; en camino + en el FIFO + las que da la siguiente ≤ 16
    reg  [5:0] vuelo_sim;
    reg  [8:0] fase_sim;
    wire [9:0] suma_sim = fase_sim + 10'd1;
    wire [9:0] k_sim = suma_sim / 10'd128;
    wire entra_sim = s_x_valid & s_x_ready;
    assign credito_x = ({1'b0, f_sim_ocupacion} + vuelo_sim + 6'd1) <= 6'd16;
    always @(posedge clk)
        if (rst_nucleo) begin
            vuelo_sim <= 6'd0;
            fase_sim <= 9'd0;
        end else begin
            vuelo_sim <= vuelo_sim + (entra_sim ? k_sim : 10'd0) - n_sim_val;
            if (entra_sim) fase_sim <= suma_sim - k_sim * 10'd128;
        end

    lora_rx #(.SF(SF), .TABLA(TABLA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_re(n_ent_re),
        .ent_im(n_ent_im),
        .sim_val(n_sim_val),
        .sim(n_sim),
        .pico(n_pico)
    );
endmodule
