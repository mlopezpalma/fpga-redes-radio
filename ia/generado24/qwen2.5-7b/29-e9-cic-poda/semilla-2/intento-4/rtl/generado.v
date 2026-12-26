module cic_poda #(parameter R=16, parameter N=4, parameter M=1, parameter WIN=16, parameter WOUT=16, parameter PODA={1, 4, 7, 10, 11, 12, 13, 14, 16})(input clk, input rst, input signed [WIN-1:0] x, input x_val, output reg signed [WOUT-1:0] y, output reg y_val);
    localparam B = (R >> M) - 1;
    localparam LATENCIA = N + 1;

    reg signed [WIN-1:0] xs [0:N];
    reg signed [WOUT-1:0] ys [0:LATENCIA];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < N + 1; i = i + 1) begin
                xs[i] <= 0;
                ys[i] <= 0;
            end
            y_val <= 0;
        end else if (x_val) begin
            xs[0] <= x;
            for (int i = 1; i < N + 1; i = i + 1) begin
                xs[i] <= xs[i-1];
            end
            ys[LATENCIA] <= 0;
            for (genvar j = 0; j < LATENCIA - 1; j = j + 1) begin
                ys[j+1] <= ys[j];
            end
        end else if (LATENCIA == 0) begin
            y_val <= 1;
            y <= {WOUT{1'b0}};
            for (genvar i = 0; i < N; i = i + 1) begin
                reg signed [B:0] integrador = xs[i];
                if (~PODA[i]) integrador = 0;
                ys[0] += integrador >> (B - WOUT);
            end
            y <= ys[0];
        end else begin
            y_val <= 0;
        end
    end

endmodule
