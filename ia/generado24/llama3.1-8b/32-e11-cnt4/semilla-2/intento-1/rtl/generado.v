module tmds_encoder (
    input clk,
    input rst,
    input [31:0] de,
    output reg [9:0] q
);

// Componentes del codificador TMDSTMDS
wire [1:0] c;
wire [7:0] d;

tmds_encoder_cnt cnt (
    .clk(clk),
    .rst(rst),
    .de(de),
    .d(d),
    .q(q)
);

endmodule

// Módulo de codificación TMDSTMDS con división de disparidad acumulada por 2
module tmds_encoder_div (
    input clk,
    input rst,
    input [31:0] de,
    output reg [9:0] q
);

reg signed [3:0] div_disparity;
reg signed [3:0] accum_disparity;

always @(posedge clk) begin
    if (rst) begin
        div_disparity <= 0;
        accum_disparity <= 0;
    end else begin
        // Cálculo de disparidad acumulada dividida por 2
        div_disparity <= {accum_disparity[3], (accum_disparity[2] + accum_disparity[1]) / 2, accum_disparity[1:0]};
        
        // Actualización de la disparidad acumulada
        if (de[31]) begin
            accum_disparity <= {accum_disparity[3], 1, accum_disparity[1:0]};
        end else if (de[30]) begin
            accum_disparity <= {accum_disparity[3], -1, accum_disparity[1:0]};
        end else if (de[29]) begin
            accum_disparity <= {accum_disparity[3], 0, accum_disparity[1:0]};
        end else if (de[28]) begin
            accum_disparity <= {accum_disparity[3], -2, accum_disparity[1:0]};
        end else if (de[27]) begin
            accum_disparity <= {accum_disparity[3], 2, accum_disparity[1:0]};
        end else if (de[26]) begin
            accum_disparity <= {accum_disparity[3], -3, accum_disparity[1:0]};
        end else if (de[25]) begin
            accum_disparity <= {accum_disparity[3], 3, accum_disparity[1:0]};
        end else if (de[24]) begin
            accum_disparity <= {accum_disparity[3], -4, accum_disparity[1:0]};
        end else if (de[23]) begin
            accum_disparity <= {accum_disparity[3], 4, accum_disparity[1:0]};
        end else if (de[22]) begin
            accum_disparity <= {accum_disparity[3], -5, accum_disparity[1:0]};
        end else if (de[21]) begin
            accum_disparity <= {accum_disparity[3], 5, accum_disparity[1:0]};
        end else if (de[20]) begin
            accum_disparity <= {accum_disparity[3], -6, accum_disparity[1:0]};
        end else if (de[19]) begin
            accum_disparity <= {accum_disparity[3], 6, accum_disparity[1:0]};
        end else if (de[18]) begin
            accum_disparity <= {accum_disparity[3], -7, accum_disparity[1:0]};
        end else if (de[17]) begin
            accum_disparity <= {accum_disparity[3], 7, accum_disparity[1:0]};
        end else if (de[16]) begin
            accum_disparity <= {accum_disparity[3], -8, accum_disparity[1:0]};
        end else if (de[15]) begin
            accum_disparity <= {accum_disparity[3], 8, accum_disparity[1:0]};
        end else if (de[14]) begin
            accum_disparity <= {accum_disparity[3], -9, accum_disparity[1:0]};
        end else if (de[13]) begin
            accum_disparity <= {accum_disparity[3], 9, accum_disparity[1:0]};
        end else if (de[12]) begin
            accum_disparity <= {accum_disparity[3], -10, accum_disparity[1:0]};
        end else if (de[11]) begin
            accum_disparity <= {accum_disparity[3], 10, accum_disparity[1:0]};
        end else if (de[10]) begin
            accum_disparity <= {accum_disparity[3], -11, accum_disparity[1:0]};
        end else if (de[9]) begin
            accum_disparity <= {accum_disparity[3], 11, accum_disparity[1:0]};
        end else if (de[8]) begin
            accum_disparity <= {accum_disparity[3], -12, accum_disparity[1:0]};
        end else if (de[7]) begin
            accum_disparity <= {accum_disparity[3], 12, accum_disparity[1:0]};
        end else if (de[6]) begin
            accum_disparity <= {accum_disparity[3], -13, accum_disparity[1:0]};
        end else if (de[5]) begin
            accum_disparity <= {accum_disparity[3], 13, accum_disparity[1:0]};
        end else if (de[4]) begin
            accum_disparity <= {accum_disparity[3], -14, accum_disparity[1:0]};
        end else if (de[3]) begin
            accum_disparity <= {accum_disparity[3], 14, accum_disparity[1:0]};
        end else if (de[2]) begin
            accum_disparity <= {accum_disparity[3], -15, accum_disparity[1:0]};
        end else if (de[1]) begin
            accum_disparity <= {accum_disparity[3], 15, accum_disparity[1:0]};
        end else if (de[0]) begin
            accum_disparity <= {accum_disparity[3], -16, accum_disparity[1:0]};
        end
    end

    // Actualización de la salida con la disparidad acumulada dividida por 2
    q <= {div_disparity[3] ? (div_disparity[2] < 0) : div_disparity[2], div_disparity[1:0]};
end

endmodule
