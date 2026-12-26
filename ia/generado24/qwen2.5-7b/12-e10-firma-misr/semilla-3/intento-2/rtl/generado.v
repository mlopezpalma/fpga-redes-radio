module carga_misr #(parameter K=4, parameter W=16, parameter POLY=16'hB400, parameter CICLOS=300) (input clk, input rst, output reg [W-1:0] firma, output fin);
    reg [K-1:0] l;
    reg [W-1:0] m, x[K-1:0], a[K-1:0];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            l <= {K{1'b1}};
            m <= 0;
            x <= '{default: 0};
            a <= '{default: 0};
            fin <= 0;
        end else begin
            if (CICLOS != 0 && cuenta == CICLOS) begin
                fin <= 1;
            end else begin
                for (i = 0; i < K; i = i + 1) begin
                    a[i] <= (a[i] + (l[i] ^ l[(i + 1) % K])) & ((2**W)-1);
                    x[i] <= (x[i-1] ? 1 : 0) ^ a[i];
                end
                m <= (m >> 1) ^ (POLY if m[0] else 0) ^ x[K-1];
                l <= {l[K-2:0], l[K-1] ^ l[0]};
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            firma <= 0;
            cuenta <= 0;
        end else begin
            if (CICLOS != 0 && cuenta == CICLOS) begin
                firma <= m;
            end else begin
                for (i = 0; i < K; i = i + 1) begin
                    a[i] <= (a[i] + (l[i] ^ l[(i + 1) % K])) & ((2**W)-1);
                    x[i] <= (x[i-1] ? 1 : 0) ^ a[i];
                end
            end
        end
    end

    reg [32-1:0] cuenta;

endmodule
