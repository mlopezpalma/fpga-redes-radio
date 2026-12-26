module correlador_binario #(parameter LN=6, B=8, parameter W=B+LN+1) (input clk, rst, val, input signed [B-1:0] x, output reg signed [W-1:0] y, output reg listo);
    localparam N = 2**LN;
    
    function signed sign(signed num);
        if (num == 0) begin
            return 0;
        end else if (num > 0) begin
            return 1;
        end else begin
            return -1;
        end
    endfunction

    reg signed [W-1:0] buffer [N-1:0];
    reg [LN-1:0] i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer j = 0; j < N; j = j + 1) begin
                buffer[j] <= 0;
            end
            y <= 0;
            listo <= 0;
            i <= 0;
        end else begin
            if (val) begin
                buffer[i] <= x * sign(buffer[i]);
                for (integer j = N-2; j >= 0; j = j - 1) begin
                    buffer[j+1] <= buffer[j];
                end
                i <= i + 1;
            end

            if (~listo && i >= N-1) begin
                y <= 0;
                listo <= 1;
                i <= 0; // Reset the index after the first valid output
            end else if (i >= N-1) begin
                y <= sign(buffer[0]) * buffer[0];
                listo <= ~listo;
                i <= i + 1;
            end
        end
    end

endmodule
