module arbitro #(
    parameter N = 4
)(
    input wire clk,
    input wire rst_n,
    input wire [N-1:0] req,
    output reg [N-1:0] gnt,
    output reg ptr
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            gnt <= 0;
            ptr <= 0;
        end else begin
            // Calculate the next pointer value
            integer i, j, idx;
            wire [N-1:0] orden = {ptr + N, ptr};
            for (i = 0; i < N; i = i + 1) begin
                if ((req >> i) & 1) begin
                    idx = i;
                    break;
                end else if (i == N - 1) begin
                    gnt <= 0;
                    ptr <= ptr;
                end
            end

            // Mutant m3: skip to the last pointer in a specific condition
            if (idx == N - 1 && req == {N{1}}) idx = 0;

            // Update the grant and pointer based on the current state
            gnt <= 1 << idx;
            ptr <= idx + 1;
        end
    end

endmodule

module arbitro_formal #(
    parameter N = 4
);
    reg clk, rst_n;
    wire [N-1:0] req;
    reg [N-1:0] gnt;
    reg ptr;

    // Formal verification properties (P1-P4)
    property P1; @(posedge clk) disable iff (!rst_n) (gnt == 0 |-> ptr != 0); endproperty
    property P2; @(posedge clk) disable iff (!rst_n) (req[i] & gnt[j]) implies (i == j); endproperty
    property P3; @(posedge clk) disable iff (!rst_n) (~gnt[i] |-> ~req[i]); endproperty
    property P4; @(posedge clk) disable iff (!rst_n) (gnt[i] & req[j]) implies (i <= j + 1); endproperty

    assert property (P1);
    assert property (P2);
    assert property (P3);
    assert property (P4);

endmodule
