// Acelerator de 19a: esclavo Wishbone B4 segmentado
module acelerador_seg(
    input  logic clk,
    input  logic rst,

    output logic wb_cyc_o,
    output logic wb_stb_o,
    output logic wb_we_o,
    output logic [2:0] wb_adr_o,
    output logic [31:0] wb_dat_o,
    output logic [3:0] wb_sel_o,

    input  logic wb_cyc_i,
    input  logic wb_ack_i,
    input  logic wb_stb_i, // Cambio aquí
    input  logic [2:0] wb_adr_i,
    input  logic wb_we_i,
    input  logic [31:0] wb_dat_i,

    output logic wb_stall_o,
    output logic wb_ack_o
);

// Estados del acelerador
typedef enum {
    IDLE,
    ESCRIBIENDO_B,
    LEE_ACC_N_RES
} estado_t;

reg [1:0] estado;
reg [2:0] adri;
reg [31:0] bi, ai;
reg [31:0] acc_suma;
reg [31:0] n_suma;
reg [31:0] res_suma;

// Inicializaciones
initial begin
    wb_cyc_o = 1'b0;
    wb_stb_o = 1'b0;
    wb_we_o = 1'b0;
    wb_adr_o = 3'b000;
    wb_dat_o = 32'h00000000;
    wb_sel_o = 4'b1111;

    adri = 3'b000;
    bi = 32'h00000000;
    ai = 32'h00000000;
    acc_suma = 32'h00000000;
    n_suma = 32'h00000000;
    res_suma = 32'h00000000;

    estado = IDLE;
end

// Comportamiento del acelerador
always @(posedge clk) begin
    if (rst) begin
        wb_cyc_o = 1'b0;
        wb_stb_o = 1'b0;
        wb_we_o = 1'b0;
        wb_adr_o = 3'b000;
        wb_dat_o = 32'h00000000;
        wb_sel_o = 4'b1111;

        adri = 3'b000;
        bi = 32'h00000000;
        ai = 32'h00000000;
        acc_suma = 32'h00000000;
        n_suma = 32'h00000000;
        res_suma = 32'h00000000;

        estado = IDLE;
    end else begin
        case (estado)
            IDLE: begin
                if (wb_cyc_i) begin
                    // Procesar petición
                    wb_ack_o = 1'b0;
                    wb_dat_o = 32'h00000000;

                    if (wb_adr_i == 3'b010) begin
                        bi = wb_dat_i;
                        estado = ESCRIBIENDO_B;
                    end else if (wb_adr_i == 3'b011 || wb_adr_i == 3'b100) begin
                        ai = wb_dat_i;
                        acc_suma = 32'h00000000;
                        n_suma = 32'h00000000;
                        estado = LEE_ACC_N_RES;
                    end else if (wb_adr_i == 3'b101 || wb_adr_i == 3'b110) begin
                        // No procesar lectura hasta que la suma esté hecha
                        wb_stall_o = 1'b1;
                        wb_ack_o = 1'b0;
                    end else begin
                        wb_stb_o = 1'b0;
                    end
                end
            end

            ESCRIBIENDO_B: begin
                if (wb_cyc_i) begin
                    // Procesar petición
                    wb_ack_o = 1'b0;
                    wb_dat_o = 32'h00000000;

                    bi = wb_dat_i;
                    adri = wb_adr_i;
                    estado = IDLE;
                end
            end

            LEE_ACC_N_RES: begin
                if (wb_cyc_i) begin
                    // Procesar petición
                    wb_ack_o = 1'b0;
                    wb_dat_o = 32'h00000000;

                    if (wb_adr_i == 3'b011 || wb_adr_i == 3'b100) begin
                        acc_suma = acc_suma + ai;
                    end else if (wb_adr_i == 3'b101 || wb_adr_i == 3'b110) begin
                        n_suma = n_suma + ai;
                    end

                    if ((wb_adr_i == 3'b011 && acc_suma != 0) ||
                        (wb_adr_i == 3'b100 && acc_suma != 0) ||
                        (wb_adr_i == 3'b101 && n_suma != 0) ||
                        (wb_adr_i == 3'b110 && n_suma != 0)) begin
                        wb_stb_o = 1'b1;
                        wb_dat_o = {acc_suma, n_suma};
                        acc_suma = 32'h00000000;
                        n_suma = 32'h00000000;
                        estado = IDLE;
                    end else begin
                        wb_stall_o = 1'b1;
                        wb_ack_o = 1'b0;
                    end
                end
            end

            default: begin
                wb_cyc_o = 1'b0;
                wb_stb_o = 1'b0;
                wb_we_o = 1'b0;
                wb_adr_o = 3'b000;
                wb_dat_o = 32'h00000000;
                wb_sel_o = 4'b1111;

                adri = 3'b000;
                bi = 32'h00000000;
                ai = 32'h00000000;
                acc_suma = 32'h00000000;
                n_suma = 32'h00000000;
                res_suma = 32'h00000000;

                estado = IDLE;
            end
        endcase
    end
end

// Propagación de señales Wishbone
always @(posedge clk) begin
    if (rst) begin
        wb_cyc_o = 1'b0;
        wb_stb_o = 1'b0;
        wb_we_o = 1'b0;
        wb_adr_o = 3'b000;
        wb_dat_o = 32'h00000000;
        wb_sel_o = 4'b1111;

        adri = 3'b000;
        bi = 32'h00000000;
        ai = 32'h00000000;
        acc_suma = 32'h00000000;
        n_suma = 32'h00000000;
        res_suma = 32'h00000000;

        estado = IDLE;
    end else begin
        if (wb_cyc_i) begin
            wb_cyc_o = !wb_we_i;
            if (estado == LEE_ACC_N_RES && ((wb_adr_i == 3'b011) || (wb_adr_i == 3'b100))) begin
                wb_ack_o = wb_ack_i;
            end else begin
                wb_ack_o = 1'b0;
            end

            if (estado == LEE_ACC_N_RES && ((wb_adr_i == 3'b101) || (wb_adr_i == 3'b110))) begin
                wb_stall_o = 1'b1;
            end else begin
                wb_stall_o = 1'b0;
            end
        end
    end
end

endmodule
