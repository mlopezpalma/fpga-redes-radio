module mod_qam16 #(parameter L=4) (input clk, rst, d[3:0], pide, output signed [15:0] i, q, output logic iq_val);
    localparam NIVEL = 4;
    localparam [2:0][15:0] COEF = '{32'd-3, 32'd-1, 32'd1, 32'd3};
    localparam [3:0] MAPPING = '{3'b000: -3, 3'b001: -1, 3'b111: 1, 3'b110: 3};

    logic signed [15:0] ai, aq;
    reg [L-1:0] d_in;

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            d_in <= '0;
        else
            d_in <= {d_in[L-2:0], d};
    end

    always_comb begin
        ai = 16'd0;
        aq = 16'd0;
        casez ({d_in[3:2], d_in[1:0]})
            4'b0000: ai = COEF[MAPPING[3]]; aq = COEF[MAPPING[2]];
            4'b0001: ai = COEF[MAPPING[2]]; aq = COEF[MAPPING[1]];
            4'b0011: ai = COEF[MAPPING[1]]; aq = COEF[MAPPING[0]];
            4'b0010: ai = COEF[MAPPING[0]]; aq = COEF[MAPPING[3]];
        endcase
    end

    assign i = ai;
    assign q = aq;
    assign iq_val = pide;

endmodule
