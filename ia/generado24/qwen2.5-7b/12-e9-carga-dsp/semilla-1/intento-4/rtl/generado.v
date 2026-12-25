module carga_dsp #(
    parameter K = 4,
    parameter W = 16,
    localparam CICLOS = 300,
    localparam POLY = 16'hB400
) (
    input wire clk, rst,
    output reg [W-1:0] firma,
    output reg fin
);
    // Local parameters for intermediate values
    localparam W2 = W/2;
    localparam K2 = K*2;

    // Internal signals
    reg [K2-1:0] a, l_vecina;
    reg [W2-1:0] x[K-1:0];

    // LFSR Galois with W bits and polynomial POLY
    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            for (integer i = 0; i < K; i = i + 1)
                l_vecina[i*2+1:0] <= {l_vecina[i*2], 1'b0};
        else
            for (integer i = 0; i < K; i = i + 1) begin
                if (l_vecina[i*2+1])
                    l_vecina[i*2+1:0] <= {{W-1{1'b0}}, {POLY[15], POLY[14:0]}};
                else
                    l_vecina[i*2+1:0] <= {{l_vecina[i*2+1], 1'b0}};
            end
    end

    // Accumulation and XOR operations using generate blocks
    genvar i;
    generate
        for (i = 0; i < K; i = i + 1) begin : accumulation_xors
            always_ff @(posedge clk or posedge rst) begin
                if (rst)
                    a[i*K2+K2-1:(i+1)*K2-1] <= 0;
                else
                    if (i == K-1)
                        a[i*K2+K2-1:(i+1)*K2-1] <= {a[i*K2+K2-1], l_vecina[i*2+1] ^ l_vecina[(i+1)*2+1]};
                    else
                        a[i*K2+K2-1:i*K2] <= {a[i*K2+K2-1], l_vecina[i*2+1] ^ l_vecina[(i+1)*2+1]};
            end
        end
    endgenerate

    genvar j;
    generate
        for (j = 0; j < K; j = j + 1) begin : xors_and_shifts
            always_ff @(posedge clk or posedge rst) begin
                if (rst)
                    x[j] <= 0;
                else
                    x[j] <= {x[j], a[j*K2+K2-1+W2:K2]};
            end
        end
    endgenerate

    // Output signals
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            firma <= 0;
            fin <= 0;
        end else begin
            if (CICLOS != 0 && $ciclos == CICLOS)
                fin <= 1;
            else
                fin <= 0;

            // Correcting part selects to avoid out-of-range errors
            for (integer i = K-1; i >= 0; i = i - 1) begin
                if (i < W2)
                    firma[i] <= x[i][W2-1];
                else
                    firma[i] <= 1'bx; // Placeholder to avoid out-of-range warnings
            end
        end
    end

endmodule
