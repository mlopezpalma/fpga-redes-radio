module integrador_xs #(parameter W=16, parameter A=20) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x,
    input wire x_val,
    input wire resta,
    output reg [A-1:0] y,
    output reg sat
);
    reg signed [W+1:0] xs;

    always @(posedge clk) begin
        if (rst) begin
            y <= 0;
            sat <= 0;
            xs <= 0;
        end else begin
            if (x_val) begin
                xs <= {1'b0, x};
            end

            if (resta) begin
                xs <= -xs;
            end

            // Check for saturation and update y and sat accordingly
            if (abs(xs) >= 2**(A-1)) begin
                if (xs > 0) begin
                    y <= 2**(A-1)-1;
                end else begin
                    y <= -(2**(A-1));
                end
                sat <= 1;
            end else begin
                y <= xs[A-1:A-W];
                if (abs(xs) == 2**(A-1)) begin
                    sat <= 1;
                end else begin
                    sat <= 0;
                end
            end
        end
    end

    function automatic int abs(int x);
        if (x < 0) return -x;
        else return x;
    endfunction
endmodule
