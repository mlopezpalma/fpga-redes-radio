module adsb_rx #(parameter W=12, parameter K=4) (
    input wire clk,
    input wire rst,
    input wire val_in,
    input wire [W-1:0] i_in,
    input wire [W-1:0] q_in,
    output reg [235:0] msg,
    output reg [11:0] largo,
    output reg [24:0] sindrome,
    output reg msg_val
);

reg [15:0] ventana;
reg [7:0] p, s;
wire [15:0] magnitud_reg = {i_in[W-2:0], i_in[W-3:0]} > {q_in[W-2:0], q_in[W-3:0]} ? {i_in[W-2:0], i_in[W-3:0]} : {q_in[W-2:0], q_in[W-3:0]};
assign ventana = {ventana[14:0], magnitud_reg};
reg [107:0] datos;
reg [55:0] bit_ppm, nbit;
wire bit_ppm_reg = (bit_ppm[55] == 1) ? 1 : 0;
reg [235:0] msg_reg;
reg [11:0] largo_reg;
reg [24:0] sindrome_reg;

// Predefinición de los valores para PULSOS y SILENCIO
parameter PULSOS = 4'b0000_0010_0001_0000;
parameter SILENCIO = 6'd34_0000_0000;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        ventana <= 16'b0;
        p <= 8'd0;
        s <= 8'd0;
        bit_ppm <= 56'd0;
        nbit <= 56'd0;
        msg_reg <= 236'd0;
        largo_reg <= 12'd0;
        sindrome_reg <= 25'd0;
        msg_val <= 1'b0;
    end else begin
        if (val_in) begin
            ventana <= {ventana[14:0], magnitud_reg};
            p <= p + ventana[PULSOS];
            s <= s + ventana[SILENCIO];
            if (p > 120 && 3 * p > 2 * K * s &&
                ventana[0] > ventana[1] &&
                ventana[2] > ventana[1] &&
                ventana[2] > ventana[3] &&
                ventana[7] > ventana[6] &&
                ventana[7] > ventana[8] &&
                ventana[9] > ventana[8]) begin
                bit_ppm <= {bit_ppm[54:0], 1'b1};
                nbit <= 56'd0;
                largo_reg <= 12'd112;
            end else if (largo_reg == 12'd112) begin
                msg_reg = {msg_reg[234:0], bit_ppm[55]};
                sindrome_reg = crc_paralelo(msg_reg);
                msg_val <= 1'b1;
            end else if (largo_reg == 12'd56) begin
                msg_reg = {msg_reg[234:0], bit_ppm[55]};
                sindrome_reg = crc_paralelo(msg_reg);
                msg_val <= 1'b1;
            end else begin
                bit_ppm <= {bit_ppm[54:0], i_in[W-3] > q_in[W-3]};
                nbit <= nbit + 1;
                if (nbit == 28) largo_reg <= 12'd56;
            end
        end else if (msg_val) begin
            msg_reg = {msg_reg[234:0], 1'b0};
            largo_reg <= 12'd0;
            sindrome_reg <= 25'd0;
            msg_val <= 1'b0;
        end
    end
end

assign msg = msg_reg >> (largo_reg == 12'd112 ? 56 : 0);
assign largo = largo_reg;
assign sindrome = sindrome_reg;

// Definición del módulo crc_paralelo
module crc_paralelo #(parameter W=24, parameter D=1, parameter POLY=4096185, parameter INIT=0, parameter XOROUT=0, parameter REFLEJADO=0) (
    input wire [W-1:0] data,
    output reg [D-1:0] crc
);

reg [23:0] state = INIT;
always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc <= 4'd0; // Inicialización correcta para 4 bits
    end else begin
        for (integer i=0; i<W; i=i+D) begin
            state <= (state >> D) ^ ((data[i/D] ^ state[23]) & POLY);
        end
        crc <= state[D-1:0];
    end
end

endmodule

endmodule
