module arbitro #(parameter N=4) (
    input wire clk,
    input wire rst,
    input wire [N-1:0] req,
    output reg [N-1:0] gnt,
    output reg ptr
);

reg [N-1:0] ptr_reg;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        ptr_reg <= 0;
        gnt <= 0;
    end else begin
        reg [N-1:0] next_ptr;
        next_ptr = ptr_reg + 1;
        if (next_ptr == N) next_ptr = 0;

        // Find the first active request in circular order
        for (integer i = 0; i < N; i = i + 1) begin
            if ((req >> i) & 1) begin
                gnt <= 1 << i;
                ptr_reg <= next_ptr;
                return; // Exit the loop once a request is found and handled
            end
        end

        // If no request is active, keep the previous gnt and ptr unchanged
        if (gnt == 0) begin
            gnt <= gnt;
            ptr_reg <= ptr_reg;
        end
    end
end

endmodule
