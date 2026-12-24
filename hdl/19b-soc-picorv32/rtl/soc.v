// 19b-soc-picorv32: PicoRV32 con bus Wishbone, 4 KiB de RAM, el acelerador
// 19a y un puerto de salida. Mapa de memoria (bits 31:28 de la dirección):
//   0x0000_0000  RAM de 4 KiB con el programa (firmware.hex)
//   0x1000_0000  acelerador 19a (8 registros de 32 bits)
//   0x2000_0000  SALIDA: cada escritura sale por `salida` con `salida_val`
// Cualquier otra dirección responde con ack y lee 0: la CPU nunca se cuelga.
module soc #(
    parameter FIRMWARE = "firmware.hex"
) (
    input  wire        clk,
    input  wire        rst,               // síncrono, activo a nivel alto
    output reg  [31:0] salida,
    output reg         salida_val,
    output wire        trap               // la CPU se ha parado por un error
);
    // el bus del maestro (la CPU)
    wire [31:0] wb_adr, wb_dat_w;
    wire [3:0]  wb_sel;
    wire        wb_we, wb_stb, wb_cyc;
    wire [31:0] wb_dat_r;
    wire        wb_ack;

    picorv32_wb #(
        .ENABLE_COUNTERS(1), .ENABLE_COUNTERS64(0), .BARREL_SHIFTER(1),
        .ENABLE_FAST_MUL(1), .PROGADDR_RESET(32'h0), .STACKADDR(32'h1000)
    ) cpu (
        .trap(trap), .wb_rst_i(rst), .wb_clk_i(clk),
        .wbm_adr_o(wb_adr), .wbm_dat_o(wb_dat_w), .wbm_dat_i(wb_dat_r),
        .wbm_we_o(wb_we), .wbm_sel_o(wb_sel), .wbm_stb_o(wb_stb),
        .wbm_ack_i(wb_ack), .wbm_cyc_o(wb_cyc),
        .pcpi_wr(1'b0), .pcpi_rd(32'd0), .pcpi_wait(1'b0), .pcpi_ready(1'b0),
        .irq(32'd0)
    );

    // decodificador de direcciones: un STB por esclavo
    wire es_ram  = wb_adr[31:28] == 4'h0;
    wire es_acel = wb_adr[31:28] == 4'h1;
    wire es_sal  = wb_adr[31:28] == 4'h2;
    wire pide    = wb_cyc & wb_stb;

    // esclavo 0: RAM de 1024 palabras con escritura por bytes (una BRAM)
    reg  [31:0] ram [0:1023];
    reg  [31:0] ram_dat;
    reg         ram_ack;
    wire [9:0]  ram_adr = wb_adr[11:2];
    initial $readmemh(FIRMWARE, ram);
    always @(posedge clk) begin
        ram_ack <= !rst && pide && es_ram && !ram_ack;
        if (pide && es_ram && !ram_ack) begin
            if (wb_we) begin
                if (wb_sel[0]) ram[ram_adr][7:0]   <= wb_dat_w[7:0];
                if (wb_sel[1]) ram[ram_adr][15:8]  <= wb_dat_w[15:8];
                if (wb_sel[2]) ram[ram_adr][23:16] <= wb_dat_w[23:16];
                if (wb_sel[3]) ram[ram_adr][31:24] <= wb_dat_w[31:24];
            end
            ram_dat <= ram[ram_adr];
        end
    end

    // esclavo 1: el acelerador de 19a
    wire [31:0] acel_dat;
    wire        acel_ack;
    acelerador_wb acel (
        .clk(clk), .rst(rst), .wb_cyc_i(wb_cyc), .wb_stb_i(wb_stb & es_acel),
        .wb_we_i(wb_we), .wb_adr_i(wb_adr[4:2]), .wb_sel_i(wb_sel),
        .wb_dat_i(wb_dat_w), .wb_dat_o(acel_dat), .wb_ack_o(acel_ack)
    );

    // esclavo 2: puerto de salida; y el resto, que solo da ack
    reg otro_ack;
    always @(posedge clk) begin
        salida_val <= 1'b0;
        otro_ack   <= !rst && pide && !es_ram && !es_acel && !otro_ack;
        if (rst)
            salida <= 32'd0;
        else if (pide && es_sal && wb_we && !otro_ack) begin
            salida     <= wb_dat_w;
            salida_val <= 1'b1;
        end
    end

    // multiplexor de vuelta hacia la CPU
    assign wb_ack   = ram_ack | acel_ack | otro_ack;
    assign wb_dat_r = ram_ack ? ram_dat : acel_ack ? acel_dat : 32'd0;
endmodule
