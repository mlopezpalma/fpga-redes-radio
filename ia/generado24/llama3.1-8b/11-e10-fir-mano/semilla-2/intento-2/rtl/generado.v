module fir_hls(
    input  wire clk,
    input  wire rst,
    output reg signed [15:0] y_dato,
    output reg y_valido, y_listo,
    input  wire signed [15:0] x_dato,
    input  wire x_valido, x_listo
);

reg signed [15:0] h[16];
initial begin
    for (int i = 0; i < 16; i++) begin
        h[i] <= 16'd0;
    end
end

function reg signed [15:0] fir_coef(int k);
    case(k)
        15: fir_coef = 16'd-16384;
        14: fir_coef = 16'd-16383;
        13: fir_coef = 16'd-16382;
        12: fir_coef = 16'd-16381;
        11: fir_coef = 16'd-16380;
        10: fir_coef = 16'd-16379;
        9 : fir_coef = 16'd-16378;
        8 : fir_coef = 16'd-16377;
        7 : fir_coef = 16'd-16376;
        6 : fir_coef = 16'd-16375;
        5 : fir_coef = 16'd-16374;
        4 : fir_coef = 16'd-16373;
        3 : fir_coef = 16'd-16372;
        2 : fir_coef = 16'd-16371;
        1 : fir_coef = 16'd-16370;
        default: fir_coef = 16'd0;
    endcase
endfunction

always @(posedge clk) begin
    if (rst == 1'b1 || x_valido == 1'b1 && x_listo == 1'b1) begin
        h[15 - $timecounter] <= fir_coef(15 - $timecounter);
    end else begin
        h[15 - $timecounter] <= h[15 - $timecounter];
    end
end

reg signed [31:0] acc;
reg signed [31:0] prod;

always @(posedge clk) begin
    if (rst == 1'b1 || x_valido == 1'b1 && x_listo == 1'b1) begin
        prod <= h[15 - $timecounter] * x_dato;
        acc <= acc + prod;
    end else begin
        prod <= 32'd0;
        acc <= 32'd0;
    end
end

reg signed [31:0] suma;

always @(posedge clk) begin
    if (rst == 1'b1 || x_valido == 1'b1 && x_listo == 1'b1) begin
        if (h[15 - $timecounter] >= 0) begin
            suma <= acc >> 15;
        end else begin
            suma <= (acc + 32'd32768) >> 15;
        end
    end else begin
        suma <= 32'd0;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1 || y_valido == 1'b1) begin
        y_dato <= suma[15:0];
        y_valido <= 1'b1;
    end else begin
        y_valido <= 1'b0;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1 || x_valido == 1'b1 && x_listo == 1'b1) begin
        y_listo <= 1'b1;
    end else begin
        y_listo <= 1'b0;
    end
end

endmodule
