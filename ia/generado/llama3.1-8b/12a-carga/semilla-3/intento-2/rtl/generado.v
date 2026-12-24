module carga #(parameter K = 4, W = 16, POLY = 16'hB400, CICLOS = 300)(
    input rst,
    output reg [31:0] cuenta,
    output reg [W-1:0] x,
    output reg [W-1:0] a,
    output reg [W-1:0] l,
    output reg [W-1:0] firma,
    output reg fin
);

reg [$clog2(K)-1:0] i;

// LFSR de Galois
wire [W-1:0] l_j;
assign l_j = (((l[K-1] ^ POLY) & (l[K-1] != 0)) ? {l[K-1][W-2:0], 1'b1} : l[K-1]);

always @(posedge rst or posedge clk) begin
    if (rst) begin
        cuenta <= 32'd0;
        a <= W'h0000;
        l <= W'h0000;
        x <= W'h0000;
        fin <= 'b0;
    end else begin
        if (en) begin
            for (i = K-1; i >= 0; i--) begin
                a <= a + (l[i] ^ l_j);
                x <= x[i-1] ^ a;
                l <= l_j;
                cuenta <= cuenta + 32'd1;
                fin <= (CICLOS != 0 && cuenta == CICLOS);
            end
        end else begin
            a <= W'h0000;
            l <= W'h0000;
            x <= W'h0000;
        end
    end
end

assign firma = x[K-1];

// Enable
reg en;
always @(posedge rst or posedge clk) begin
    if (rst) begin
        en <= 'b0;
    end else begin
        en <= (CICLOS == 0) || (cuenta != CICLOS);
    end
end

endmodule
