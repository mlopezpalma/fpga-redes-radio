module nco_fase #(
    parameter N=32, P=12, A=16
) (
    input wire clk,
    input wire rst,
    input wire [P-1:0] desfase,
    input wire [N-1:0] fcw,
    output reg signed [A-1:0] seno,
    output reg signed [A-1:0] coseno
);

    localparam m = P - 2;
    reg [P-1:0] phase_reg;
    reg [N-1:0] phase_acc;

    always @(posedge clk) begin
        if (rst) begin
            phase_reg <= 0;
            phase_acc <= 0;
            seno <= 0;
            coseno <= 0;
        end else begin
            // Accumulate the phase with the input frequency control word
            phase_acc <= phase_acc + fcw;
            // Update the phase register after 4 cycles of accumulation
            if (phase_acc >= (1 << N)) begin
                phase_reg <= phase_reg + {P{1'b0}};
                phase_acc <= phase_acc - (1 << N);
            end
        end
    end

    always @(posedge clk) begin
        // Read the sine and cosine values from the lookup table
        if (~rst) begin
            reg [A-1:0] sin_val, cos_val;
        end else begin
            reg [P-1:0] idx = phase_reg + desfase;
            if (idx[P-1]) begin
                idx = {P{1'b0}} + ({P{1'b1}} - idx);
            end
            // Lookup the values from the table
            casez({idx[A-1:A-m], 2'b00})
                4'h0: sin_val <= -1 << (A-1);
                4'h1: sin_val <= -(1 << (A-1)) + ((idx >> m) + 1);
                default: begin
                    if (idx[m+1]) begin
                        idx = {P{1'b0}} + ({P{1'b1}} - idx);
                    end
                    cos_val <= -((idx >> m) + 1);
                end
            endcase
        end
    end

    always @(posedge clk) begin
        if (~rst) begin
            seno <= 0;
            coseno <= 0;
        end else if (phase_acc >= (1 << N)) begin
            seno <= sin_val;
            coseno <= cos_val;
        end
    end

endmodule
