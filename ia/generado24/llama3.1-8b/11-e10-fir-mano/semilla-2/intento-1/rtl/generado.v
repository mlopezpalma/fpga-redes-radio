module fir_hls(
    input  wire clk,
    input  wire rst,
    output reg signed [15:0] y_dato,
    output reg y_valido, y_listo,
    input  wire signed [15:0] x_dato,
    input  wire x_valido, x_listo
);
    reg signed [15:0] h;
    reg signed [31:0] acc;
    reg signed [31:0] prod;
    reg signed [31:0] suma;

    always @(posedge clk) begin
        if (rst == 1'b1) begin
            y_dato <= 16'd0;
            y_valido <= 1'b0;
            y_listo <= 1'b0;
            acc <= 32'd0;
        end else begin
            if (x_valido == 1'b1 && x_listo == 1'b1) begin
                prod <= h * x_dato;
                acc <= acc + prod;
                if (h >= 0) begin
                    suma <= acc >> 15;
                end else begin
                    suma <= (acc + 32'd32768) >> 15;
                end
                y_listo <= 1'b1;
            end else begin
                y_listo <= 1'b0;
            end
        end
    end

    initial begin
        h <= 16'd0;
        acc <= 32'd0;
    end

    always @(posedge clk) begin
        if (rst == 1'b1 || x_valido == 1'b1 && x_listo == 1'b1) begin
            h <= fir_coef.h[15 - $timecounter];
        end else begin
            h <= h;
        end
    end

    always @(posedge clk) begin
        if (rst == 1'b1 || y_valido == 1'b1) begin
            y_dato <= suma;
            y_valido <= 1'b1;
        end else begin
            y_valido <= 1'b0;
        end
    end

endmodule
