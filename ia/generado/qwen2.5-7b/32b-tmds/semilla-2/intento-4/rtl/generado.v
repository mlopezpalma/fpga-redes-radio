module tmds (
    input clk,
    input rst,
    input de,
    input [1:0] c,
    input [7:0] d,
    output reg [9:0] q
);

parameter LATENCIA = 2;
reg [8:0] cnt;

// Etapa 1: q_m con XOR o XNOR encadenadas, XNOR si N1(d) > 4 o si N1(d) = 4 y d[0] = 0, y q_m[8] = 1 con XOR.
always @(posedge clk or posedge rst) begin
    if (rst) begin
        cnt <= 0;
        q <= 10'b1101010100; // Carácter de control 00
    end else begin
        reg [7:0] q_m;
        int n1 = d[0];
        for (int i = 0; i < 8; i = i + 1) begin
            n1 += d[i];
        end
        if ((n1 > 4) || ((n1 == 4) && (d[0] == 0))) begin
            q_m = {c, ^{d[7:1], d[6]^d[5]^d[3]^d[2]^d[0]}};
        end else begin
            q_m = {{c, d[7]}, ^{d[6:2], d[1]}}; // q_m[8] = 1 con XOR
        end
        if (de == 0) begin
            cnt <= 0;
            q <= 10'b1101010100; // Carácter de control 00
        end else begin
            int n1_qm = q_m[7:0];
            for (int i = 0; i < 8; i = i + 1) begin
                n1_qm += q_m[i];
            end
            if ((cnt == 0) || (n1_qm == 4 - n1)) begin
                q[9:0] <= {q_m[7:0], ^q_m[8]};
            end else if (((cnt > 0) && (n1_qm > 4 - n1)) || ((cnt < 0) && (4 - n1 > n1_qm))) begin
                q[9:0] <= {{1, ~q_m[7:0]}, ^{q_m[8], 1}};
            end else begin
                q[9:0] <= {q_m[7:0], q_m[8]};
            end
            cnt <= cnt + (2 * q_m[8] - 1) + (n1_qm - 4 + n1);
        end
    end
end

endmodule
