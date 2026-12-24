module viterbi #(parameter Q=5, W=8, A=7) (
    input wire clk,
    input wire rst_n,
    input wire [Q-1:0] soft_in,
    output reg [Q-1:0] hard_out,
    output reg [W-1:0] metric_out
);
    localparam K = 7;
    typedef logic [K-1:0] state_t;

    // States and metrics
    state_t states[2**K];
    reg [W-1:0] metrics[2**K];

    // Initial state
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            for (integer i = 0; i < 2**K; i++)
                states[i] <= {K{1'b0}};
        else
            states[0] <= {K{soft_in}};
    end

    // ACS module
    genvar i, j;
    generate
        for (i = 0; i < 64; i++) begin : acs
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n)
                    metrics[i] <= '0;
                else
                    metrics[i] <= {W{1'b0}};
            end

            // Adder/Comparator logic
            always_comb begin
                for (j = 0; j < 2**K; j++) begin
                    int diff = $signed(soft_in - states[j][K-1]);
                    if (diff < 0) diff += 2**Q;
                    metrics[i] = {metrics[i][W-1:Q], Q{1'b0}};
                    if ($unsigned(metrics[i]) > $unsigned({Q{1'b0}, diff}))
                        metrics[i] = {Q{1'b0}, diff};
                end
            end

            // Winner selection
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n)
                    states[i] <= '0;
                else if (metrics[i] == metrics[0])
                    states[i] <= {states[0][K-2:0], soft_in};
                else
                    for (j = 1; j < 2**K; j++)
                        if (metrics[i] == metrics[j])
                            states[i] <= {states[j][K-2:0], soft_in};
            end
        end
    endgenerate

    // Decision logic and traceback
    reg [A-1:0] ptr;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            ptr <= '0;
        else
            hard_out <= states[ptr[K-1:K-7]][6];
    end

    // Traceback logic (simplified for brevity)
    reg [A-1:0] traceback_ptr;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            traceback_ptr <= '0;
        else
            for (integer k = A-2; k >= 0; k--)
                traceback_ptr[k] <= states[traceback_ptr[k+1]][K-7];
    end

    // Output metric and decision
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            metric_out <= '0;
        else
            metric_out <= metrics[ptr[K-1:K-7]];
    end
endmodule
