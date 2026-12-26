module fir_sis #(parameter N=21, parameter WX=16, parameter WC=18, parameter FRAC=17, parameter WA=34, parameter WO=16, localparam COEF="fir_coef.hex") (input clk, rst, x_val, input [WX-1:0] x, output reg y_val, output reg [WO-1:0] y);
    reg [WA-1:0] acc;
    reg [N-1:0] delay_line [0:N];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst)
            for (i = 0; i <= N; i = i + 1)
                delay_line[i] <= 0;
            acc <= 0;
        else if (x_val)
            for (i = 0; i < N; i = i + 1)
                delay_line[i] <= x;
            acc <= 0;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y_val <= 0;
            y <= 0;
        end else if (x_val) begin
            for (i = N-1; i > 0; i = i - 1)
                delay_line[i] <= delay_line[i-1];
            acc <= {acc[WA-2:0], delay_line[0]*$signed({{WC{delay_line[N]}, COEF[0]}})};
            for (i = 1; i < WC; i = i + 1)
                acc <= {acc[WA-2:0], delay_line[0]*$signed({{WC{delay_line[N]}, COEF[i]}})};
            y_val <= 1;
            y <= $signed(acc >> FRAC);
        end else begin
            y_val <= 0;
            y <= 0;
        end
    end

endmodule
