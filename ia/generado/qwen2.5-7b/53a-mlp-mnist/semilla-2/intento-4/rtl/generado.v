module mlp #(parameter N0=784, N1=32, N2=10, P=8, WA=32) (
    input wire clk, reset,
    input wire [97:0] img_in, ent_val,
    output reg [7:0] out
);
localparam S1 = 8;
reg [P-1:0][WA-1:0] w1[P-1:0];
reg [N1-1:0] h1[N1/P-1:0], a1[N1/P-1:0];
reg [7:0] out1, out2;

always @(posedge clk or posedge reset) begin
    if (reset) begin
        w1 <= {P{8'd0}};
        a1 <= {N1/P{32'd0}};
        h1 <= {N1/P{8'd0}};
        out1 <= 8'd0;
        out2 <= 8'd0;
    end else if (ent_val) begin
        for (genvar k = 0; k < N1/P; k = k + 1) begin : gen_h1
            reg [P-1:0][WA-1:0] w_k;
            assign w_k = w1[k*P+P-1:k];
            a1[k] <= {32'd0};
            for (genvar i = 0; i < N0; i = i + 1) begin : gen_prod
                reg [WA-1:0] prod;
                assign prod = img_in[i] * w_k[i/P];
                a1[k] <= a1[k] + prod;
            end
        end

        for (genvar k = 0; k < N1/P; k = k + 1) begin : gen_h1_act
            h1[k] <= $signed(a1[k]) >>> S1;
            if (h1[k] > 255) h1[k] <= 8'd255;
            if (h1[k] < 0) h1[k] <= 8'd0;
        end

        out1 <= {N1/P{32'd0}};
        for (genvar k = 0; k < N1/P; k = k + 1) begin : gen_out1
            reg [WA-1:0] prod;
            assign prod = h1[k] * w1[N1+k];
            out1 <= out1 + prod[7:0];
        end

        for (genvar k = 0; k < N2/P; k = k + 1) begin : gen_out2
            reg [WA-1:0] prod;
            assign prod = out1 * w1[k*N1+P-1:k*N1];
            out2 <= out2 + prod[7:0];
        end

        out <= {N2{3'b0}} + out2[N2-1:0];
    end
end
endmodule
