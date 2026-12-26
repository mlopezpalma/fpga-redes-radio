module fir_sis #(parameter N=21, parameter WX=16, parameter WC=18, parameter FRAC=17, parameter WA=34, parameter WO=16, parameter COEF="fir_coef.hex") (input clk, rst, x_val, input [WX-1:0] x, output reg [WO-1:0] y, output reg y_val);
    reg [WA-1:0] coef [N-1:0];
    integer i;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < N; i = i + 1) begin
                coef[i] <= 0;
            end
            y_val <= 0;
            y <= 0;
        end else if (x_val) begin
            for (i = 0; i < N-1; i = i + 1) begin
                coef[i] <= coef[i+1];
            end
            coef[N-1] <= x;
        end
    end
    
    reg [WA-1:0] sum [N-2:0];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < N-2; i = i + 1) begin
                sum[i] <= 0;
            end
            y_val <= 0;
            y <= 0;
        end else if (x_val) begin
            reg [WA-1:0] acc;
            for (i = 0; i < N-2; i = i + 1) begin
                sum[i] <= coef[i+1] * sum[i];
            end
            acc = 0;
            for (i = 0; i < N-2; i = i + 1) begin
                acc <= acc + sum[i];
            end
            y_val <= 1;
            y <= {acc[WO+:WO], 1'b0}[(acc >> FRAC) + 1'b1][WO-1:0];
        end else if (y_val) begin
            y_val <= 0;
            y <= 0;
        end
    end
    
endmodule
