module nco_fase #(parameter N=32, parameter P=12, parameter A=16)(
    input clk,
    input rst,
    input [P-1:0] desfase,
    input [N-1:0] fcw,
    output reg signed [A-1:0] seno,
    output reg signed [A-1:0] coseno
);
    reg [P-1:0] phase_reg;
    reg [N-1:0] accumulator;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase_reg <= 0;
            accumulator <= 0;
            seno <= 0;
            coseno <= 0;
        end else begin
            // Accumulate the phase with the input desfase and fcw
            phase_reg <= phase_reg + {desfase, N-P};
            if (phase_reg >= (1 << P)) begin
                phase_reg <= phase_reg - (1 << P);
            end

            // Update accumulator with new phase value
            accumulator <= accumulator + fcw;
            if (accumulator >= (1 << N)) begin
                accumulator <= accumulator - (1 << N);
            end

            // Read from the sine and cosine tables
            reg signed [A-1:0] sine_val, cos_val;
            integer idx = phase_reg[30:2];
            if (idx < 4096) begin
                sine_val = -tab[sin_table[idx]] + tab[sin_table[idx+1]];
                cos_val = -tab[cos_table[idx]] + tab[cos_table[idx+1]];
            end else begin
                idx = idx - 4096;
                sine_val = -tab[sin_table[idx]] + tab[sin_table[idx+1]];
                cos_val = -tab[cos_table[idx]] + tab[cos_table[idx+1]];
            end

            // Assign the results to outputs with appropriate signs
            if (phase_reg[P-2]) begin
                seno <= -sine_val;
                coseno <= -cos_val;
            end else begin
                seno <= sine_val;
                coseno <= cos_val;
            end
        end
    end

    // Assume the following are defined elsewhere in your code or as parameters
    parameter [4095:0] sin_table = 'h123456789abcdef0;  // Example table, replace with actual values from rtl/tabla_cuarto.hex
    parameter [4095:0] cos_table = 'h123456789abcdef0;  // Example table, replace with actual values from rtl/tabla_cuarto.hex

    initial begin
        integer i;
        for (i = 0; i < 4096; i = i + 1) begin
            tab[i] = -tab[sin_table[i]] + tab[sin_table[i+1]];
            if (i >= 2048) begin
                tab[i] = -tab[cos_table[i-2048]] + tab[cos_table[i-2047]];
            end else begin
                tab[i] = -tab[sin_table[i]] + tab[sin_table[i+1]];
            end
        end
    end

    reg signed [A-1:0] tab [0:4095];

endmodule
