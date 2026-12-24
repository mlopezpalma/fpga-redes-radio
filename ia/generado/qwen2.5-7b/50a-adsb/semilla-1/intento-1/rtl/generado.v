module adsb_rx #(
    parameter W = 12,
    parameter K = 4
) (
    input clk,
    input rst,
    input val_in,
    input [W-1:0] i_in,
    input [W-1:0] q_in,
    output reg [359:0] msg,
    output reg [7:0] largo,
    output reg [24:0] sindrome,
    output reg msg_val
);
    localparam W_MAG = 6; // Magnitud se puede representar en 6 bits
    reg [W-1:0] ventana [15:0];
    reg [31:0] magnitud_reg;
    reg deteccion;
    reg [24:0] paridad_reg;
    reg [7:0] bit_ppm, nbit;

    always @(posedge clk) begin
        if (rst) begin
            msg <= 360'b0;
            largo <= 8'h00;
            sindrome <= 25'b0;
            msg_val <= 1'b0;
            deteccion <= 1'b0;
            paridad_reg <= 25'b0;
            bit_ppm <= 8'h00;
            nbit <= 8'h00;
        end else begin
            if (val_in) begin
                for (int i = 0; i < 16; i = i + 1) begin
                    ventana[i] <= ventana[i+1];
                end
                ventana[15] <= magnitud(i_in, q_in);
                magnitud_reg <= ventana[7];
                bit_ppm <= {bit_ppm[6:0], (ventana[7] > magnitud_reg) ? 8'b1 : 8'b0};
                nbit <= {nbit[7:0], (ventana[7] > magnitud_reg) ? 8'b1 : 8'b0};

                if (deteccion && bit_ppm == 96) begin
                    deteccion <= 1'b0;
                    paridad_reg <= 25'b0;
                end else if (!deteccion && bit_ppm[7:4] > 0) begin
                    deteccion <= 1'b1;
                    msg_val <= 1'b0;
                    largo <= nbit[7];
                    parity_gen #(.W(24)) parity_inst (.din(nbit), .paridad(paridad_reg));
                end

                if (deteccion && bit_ppm == 96) begin
                    msg_val <= 1'b1;
                    reg [359:0] msg_reg;
                    for (int j = 0; j < 24; j = j + 1) begin
                        msg_reg[j*8+7:j*8] <= paridad_reg[24-j-1];
                    end
                    for (int k = 0; k < 112; k = k + 1) begin
                        msg_reg[k*8+7:k*8] <= nbit[(k+24)*8+k];
                    end
                    if (largo == 8'h01) begin
                        for (int l = 0; l < 56; l = l + 1) begin
                            msg_reg[l*8+7:l*8] <= 8'b0;
                        end
                    end
                    msg <= {msg_val, msg_reg};
                end else if (!deteccion && bit_ppm[7:4] == 96) begin
                    deteccion <= 1'b0;
                    sindrome <= paridad_reg ^ {24{paridad_reg[23]}};
                    msg_val <= 1'b0;
                end
            end else if (msg_val && (bit_ppm != 96)) begin
                msg_val <= 1'b0;
            end
        end
    end

    function [W-1:0] magnitud(input [W-1:0] i, input [W-1:0] q);
        return {((abs(i) > abs(q)) ? abs(i) : abs(q)), ((abs(i) < abs(q)) ? abs(i) >> 1 : abs(q) >> 1)};
    endfunction

endmodule

module parity_gen #(
    parameter W = 24
) (
    input [W-1:0] din,
    output reg [24:0] paridad
);
    always @(posedge clk) begin
        if (rst) begin
            paridad <= 25'b0;
        end else begin
            paridad_gen #(.W(W)) gen_inst (.din(din), .paridad(paridad));
        end
    end

endmodule

module parity_gen #(
    parameter W = 24
) (
    input [W-1:0] din,
    output reg [24:0] paridad
);
    integer i;
    always @(posedge clk) begin
        if (rst) begin
            paridad <= 25'b0;
        end else begin
            for (i = 0; i < W; i = i + 1) begin
                paridad[i] <= din[W-1-i];
            end
        end
    end

endmodule
