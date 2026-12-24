module tmds (
    input wire clk,
    input wire rst,
    input wire de,
    input wire [1:0] c,
    input wire [7:0] d,
    output reg [9:0] q
);
    localparam LATENCIA = 2;
    reg [8:0] cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 0;
            q <= 10'b1101010100; // Carácter de control 00
        end else if (!de && cnt == LATENCIA - 1) begin
            case(c)
                2'b00: q <= 10'b1101010100;
                2'b01: q <= 10'b0010101011;
                2'b10: q <= 10'b0101010100;
                2'b11: q <= 10'b1010101011;
            endcase
        end else if (de) begin
            reg [8:0] q_m;

            // Etapa 1: Calcular q_m[7:0]
            q_m[7:0] = d ^ cnt;
            q_m[8] = ~(&q_m[7:0]);

            int n1, n0;
            n1 = count_ones(q_m[7:0]);
            n0 = 8 - n1;

            if ((cnt == 0) || (n1 == n0)) begin
                q_m[9] = ~q_m[8];
            end else if (((cnt > 0 && n1 > n0) || (cnt < 0 && n0 > n1))) begin
                q_m[9] = 1;
            end else begin
                q_m[9] = 0;
            end

            cnt <= cnt + (n1 - n0) * sign_extend(cnt);
            q <= q_m;
        end else if (cnt < LATENCIA - 1) begin
            cnt <= cnt + 1;
        end else if (cnt == LATENCIA - 1) begin
            cnt <= 0;
        end
    end
endmodule

function automatic int count_ones(input [7:0] x);
    integer i, ones;
    for (i = 0; i < 8; i = i + 1) begin
        if (x[i]) ones = ones + 1;
    end
    return ones;
endfunction

function automatic int sign_extend(input int x);
    if (x >= 0) return x << 1;
    else       return (x - 1) << 1 | 1;
endfunction
