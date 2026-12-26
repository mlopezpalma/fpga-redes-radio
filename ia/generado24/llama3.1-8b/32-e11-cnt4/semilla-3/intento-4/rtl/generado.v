module top;
    reg clk, rst;
    reg de;
    reg [1:0] c;
    reg [7:0] d;
    wire [9:0] q;
    wire [3:0] cnt_sign;

    always #10 clk <= ~clk; // Genera un reloj
    initial begin
        rst <= 1'b1;
        de <= 1'b0;
        c <= 2'b00;
        d <= 8'hFF;
        #20 rst <= 1'b0;
    end

    tmds_encoder encoder(
        .clk(clk),
        .rst(rst),
        .de(de),
        .c(c),
        .d(d),
        .q(q),
        .cnt_sign(cnt_sign)
    );

endmodule
