module pwm #(parameter W=8) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x,
    output reg y
);
    localparam m = (1 << W) - 1;
    reg [W-1:0] c, d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            c <= 0;
            d <= 0;
        end else begin
            if (c == 0) begin
                d <= ((x + (1 << (W - 1))) & m);
            end
            if (c < d) begin
                y <= 1;
            end else begin
                y <= 0;
            end
            c <= c + 1;
        end
    end
endmodule

module checker (
    input wire clk,
    input wire rst,
    input wire [24:0] x,
    output reg [24:0] result
);
    localparam W = 8;
    pwm #(.W(W)) dut (
        .clk(clk),
        .rst(rst),
        .x(x),
        .y(dut_y)
    );
    reg [24:0] count_ones;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            result <= 0;
            count_ones <= 0;
        end else begin
            count_ones <= {count_ones[23:0], dut_y};
            if (~dut_y) begin
                count_ones <= 0;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || ~clk) begin
            result <= 0;
        end else begin
            result <= {result[23:0], (count_ones[W-1] == x[W-1])};
        end
    end
endmodule
