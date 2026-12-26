module sd_lvds_r64 (
    input wire clk,
    input wire rst,
    input wire comp,
    output reg [11:0] fb,
    output reg y_val
);
    localparam R = 64;
    localparam N = 2;
    localparam WOUT = 12;
    localparam B = 2 + 2 * 6; // 14 bits

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            y_val <= 1'b0;
        else
            y_val <= comp;
    end

    assign fb = {WOUT{y_val[11]}};

    always_comb begin
        reg [B-1:0] B_int;
        B_int = y_val * R * N * R * N;
        B_int = B_int >> N;
        if (B_int > 2047)
            B_int = 2047; // Limitar a 12 bits de salida
        fb = B_int[11:0];
    end

endmodule
