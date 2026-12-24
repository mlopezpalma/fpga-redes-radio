module arbitro #(parameter N = 4)
    (
        input  logic clk,
        input  logic rst,
        input  logic [N-1:0] req,
        output logic [N-1:0] gnt
    );

    reg [N-1:0] ptr;
    reg [N-1:0] gnt_reg;

    always @(posedge clk)
        if (rst)
            ptr <= 0;
        else
            ptr <= ptr + 1;

    always @(posedge clk)
        if (rst)
            gnt_reg <= 0;
        else begin
            logic [N-1:0] idx;
            if (req == (1 << N) - 1) begin
                idx = ptr + (ptr < N-1 ? 1 : 0);
            end
            else begin
                for (int i = 0; i < N; i++) begin
                    if ((req >> i) & 1)
                        idx[i] = 1;
                end
                idx[ptr] = 1;
            end
            gnt_reg <= 1 << idx.ptr;
        end

    always @(posedge clk)
        gnt <= gnt_reg;

endmodule
