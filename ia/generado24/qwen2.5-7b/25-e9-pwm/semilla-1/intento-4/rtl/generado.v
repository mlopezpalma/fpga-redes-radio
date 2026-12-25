module pwm #(
    parameter W = 8
)(input wire clk, input wire rst, input wire signed [W-1:0] x, output reg y);
    localparam m = (1 << W) - 1;
    reg [W-1:0] c, d;

    always @(posedge clk or posedge rst) begin
        if (rst)
            c <= 0;
        else
            c <= c + 1;
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            d <= {W{1'b0}};
        else if (c == 0)
            d <= ((x + {W{1'b1}}) & m);
    end

    always @* begin
        y = c < d;
    end
endmodule

module tb_pwm;
    reg clk, rst;
    reg signed [7:0] x;
    wire y;

    pwm #(.W(8)) uut (
        .clk(clk), .rst(rst), .x(x), .y(y)
    );

    initial begin
        // Configuración de la semilla para la prueba aleatoria
        $randomize(x, seed=12345);
        clk = 0;
        rst = 1;
        #10;
        rst = 0;

        // Prueba por 100 ciclos
        for (int i = 0; i < 100; i = i + 1) begin
            x = $randomize(x, seed=12345);
            #5 clk = ~clk;
        end

        // Fin de la prueba
        #50;
        $stop;
    end

    always #1 clk = ~clk;

    initial begin
        $dumpfile("pwm.vcd");
        $dumpvars(0, tb_pwm);
    end
endmodule
