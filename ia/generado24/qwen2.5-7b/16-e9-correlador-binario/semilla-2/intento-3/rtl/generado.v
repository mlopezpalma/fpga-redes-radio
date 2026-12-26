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
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i=0; i<N; i=i+1) begin
                buffer[i] <= 0;
            end
            y <= 0;
            listo <= 0;
        end else begin
            if (val) begin
                buffer[N-1] <= x * sign(buffer[N-1]);
                for (i=N-2; i>=0; i=i-1) begin
                    buffer[i+1] <= buffer[i];
                end
            end

            if (~listo && (i >= N-1)) begin
                y <= 0;
                listo <= 1;
            end else if ((i >= N-1) && (listo || i < N-1)) begin
                y <= sign(buffer[0]) * buffer[0];
                listo <= ~listo;
            end
        end
    end

endmodule
