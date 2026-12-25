module carga_dsp #(parameter K=4, parameter W=16, parameter POLY=16'hB400, parameter CICLOS=300) (
    input wire clk,
    input wire rst,
    output reg [W-1:0] firma,
    output reg fin
);

reg [CICLOS+7:0] cuenta;
reg [K*W-1:0] a[K-1:0];
reg [W-1:0] l[K-1:0];
reg [W-1:0] x[K-1:0];

initial begin
    if (rst) reset();
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (integer i = 0; i < K; i = i + 1) begin
            l[i] <= {i+1};
            a[i] <= 0;
            x[i] <= 0;
        end
        cuenta <= 0;
    end else if (cuenta < CICLOS) begin
        for (integer i = 0; i < K; i = i + 1) begin
            a[i] <= a[i] + l[i] * l[(i + 1) % K];
        end
        x[0] <= {W{1'b0}};
        for (integer i = 1; i < K; i = i + 1) begin
            x[i] <= x[i-1] ^ a[i][W+:W];
        end
    end else if (cuenta == CICLOS) begin
        for (integer i = 0; i < K; i = i + 1) begin
            x[i] <= x[i] ^ a[i][W+:W];
        end
        firma <= x[K-1];
        fin <= 1;
    end else if (cuenta >= CICLOS) begin
        firma <= x[K-1];
        fin <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (integer i = 0; i < K; i = i + 1) begin
            l[i] <= {l[i][W-2:0], 1'b0} ^ {(i+1)[W-1:1], 1'b0};
        end
    end else if (cuenta < CICLOS) begin
        for (integer i = 0; i < K; i = i + 1) begin
            l[i] <= {l[i][W-2:0], 1'b0} ^ {(i+1)[W-1:1], 1'b0};
        end
    end else if (cuenta == CICLOS) begin
        for (integer i = 0; i < K; i = i + 1) begin
            l[i] <= {l[i][W-2:0], 1'b0} ^ {(i+1)[W-1:1], 1'b0};
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        firma <= 0;
        fin <= 0;
    end else if (ciclos == CICLOS && cuenta >= CICLOS) begin
        firma <= x[K-1];
        fin <= 1;
    end
end

always @(posedge clk or posedge rst) begin
    if (!rst) begin
        cuenta <= 0;
    end else begin
        cuenta <= cuenta + 1;
    end
end

function void reset();
    for (integer i = 0; i < K; i = i + 1) begin
        l[i] <= {i+1};
        a[i] <= 0;
        x[i] <= 0;
    end
    cuenta <= 0;
endfunction

endmodule
