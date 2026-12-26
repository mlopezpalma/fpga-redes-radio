module tmds_encoder (
    input clk,
    input rst,
    input [31:0] de,
    output reg [9:0] q
);

// Módulo de codificación TMDSTMDS con división de disparidad acumulada por 2
module tmds_encoder_div (
    input clk,
    input rst,
    input [31:0] de,
    output reg signed [3:0] div_disparity
);

reg signed [3:0] accum_disparity;

always @(posedge clk) begin
    if (rst) begin
        accum_disparity <= 0;
    end else begin
        // Cálculo de disparidad acumulada dividida por 2
        case (de[31:28])
            4'b0000: accum_disparity <= {accum_disparity[3], 1, accum_disparity[1:0]};
            4'b0001: accum_disparity <= {accum_disparity[3], -1, accum_disparity[1:0]};
            4'b0010: accum_disparity <= {accum_disparity[3], 0, accum_disparity[1:0]};
            4'b0011: accum_disparity <= {accum_disparity[3], -2, accum_disparity[1:0]};
            4'b0100: accum_disparity <= {accum_disparity[3], 2, accum_disparity[1:0]};
            4'b0101: accum_disparity <= {accum_disparity[3], -3, accum_disparity[1:0]};
            4'b0110: accum_disparity <= {accum_disparity[3], 3, accum_disparity[1:0]};
            4'b0111: accum_disparity <= {accum_disparity[3], -4, accum_disparity[1:0]};
            4'b1000: accum_disparity <= {accum_disparity[3], 4, accum_disparity[1:0]};
            default: accum_disparity <= {accum_disparity[3], 0, accum_disparity[1:0]};
        endcase
        
        // Actualización de la disparidad acumulada dividida por 2
        div_disparity <= {accum_disparity[3] ? (accum_disparity[2] < 0) : accum_disparity[2], accum_disparity[1:0]};
    end
end

endmodule

// Módulo de codificación TMDSTMDS con cuenta completa
module tmds_encoder_cnt (
    input clk,
    input rst,
    input [31:0] de,
    output reg [9:0] q
);

reg signed [3:0] accum_disparity;

always @(posedge clk) begin
    if (rst) begin
        accum_disparity <= 0;
    end else begin
        // Cálculo de disparidad acumulada
        case (de[31:28])
            4'b0000: accum_disparity <= {accum_disparity[3], 1, accum_disparity[1:0]};
            4'b0001: accum_disparity <= {accum_disparity[3], -1, accum_disparity[1:0]};
            4'b0010: accum_disparity <= {accum_disparity[3], 0, accum_disparity[1:0]};
            4'b0011: accum_disparity <= {accum_disparity[3], -2, accum_disparity[1:0]};
            4'b0100: accum_disparity <= {accum_disparity[3], 2, accum_disparity[1:0]};
            4'b0101: accum_disparity <= {accum_disparity[3], -3, accum_disparity[1:0]};
            4'b0110: accum_disparity <= {accum_disparity[3], 3, accum_disparity[1:0]};
            4'b0111: accum_disparity <= {accum_disparity[3], -4, accum_disparity[1:0]};
            4'b1000: accum_disparity <= {accum_disparity[3], 4, accum_disparity[1:0]};
            default: accum_disparity <= {accum_disparity[3], 0, accum_disparity[1:0]};
        endcase
        
        // Actualización de la cuenta completa
        q <= {accum_disparity[3] ? (accum_disparity[2] < 0) : accum_disparity[2], accum_disparity[1:0]};
    end
end

endmodule

// Módulo raíz que combina los módulos anteriores
module tmds (
    input clk,
    input rst,
    input [31:0] de,
    output reg signed [3:0] div_disparity,
    output reg [9:0] q_cnt
);

tmds_encoder_div encoder_div (
    .clk(clk),
    .rst(rst),
    .de(de),
    .div_disparity(div_disparity)
);

tmds_encoder_cnt encoder_cnt (
    .clk(clk),
    .rst(rst),
    .de(de),
    .q(q_cnt)
);

endmodule

// Módulo de prueba
module tmds_test (
    input clk,
    input rst,
    output reg [31:0] de
);

reg [3:0] count;

always @(posedge clk) begin
    if (rst) begin
        count <= 0;
    end else begin
        count <= count + 1;
        
        // Generar datos para la entrada de codificación TMDSTMDS
        case (count)
            4'd0: de <= 32'h00000001;
            4'd1: de <= 32'h00000011;
            default: de <= 32'h00000000;
        endcase
    end
end

endmodule

// Módulo principal que combina los módulos anteriores
module tmds_top (
    input clk,
    input rst,
    output reg [9:0] q
);

tmds_encoder encoder (
    .clk(clk),
    .rst(rst),
    .de(de),
    .q(q)
);

wire [31:0] de;

tmds_test test (
    .clk(clk),
    .rst(rst),
    .de(de)
);

endmodule
