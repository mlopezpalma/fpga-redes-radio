module priority #(parameter N=4) (input clk, input rst, input [N-1:0] req, output reg [N-1:0] gnt);
    reg [N-1:0] pending;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            gnt <= 0;
            pending <= 0;
        end else begin
            gnt <= 0;
            for (integer i = 0; i < N; i = i + 1) begin
                if (req[i] && ~pending[i]) begin
                    gnt <= {gnt[N-1:i+1], 1'b1, gnt[i-1:0]};
                    pending <= {pending[N-2:0], 1'b0};
                    break;
                end else if (~pending[i]) begin
                    pending <= {pending[N-2:0], 1'b1};
                end
            end
        end
    end
endmodule
