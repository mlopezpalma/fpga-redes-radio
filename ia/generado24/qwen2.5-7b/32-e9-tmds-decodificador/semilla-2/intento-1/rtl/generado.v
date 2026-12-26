module tmds_dec (
    input wire clk,
    input wire rst,
    input wire [9:0] q,
    output reg de,
    output reg [1:0] c,
    output reg [7:0] d
);

reg [31:0] cod;
reg [4:0] cnt;

always @(posedge clk or posedge rst) begin
    if (rst)
        cnt <= 5'b0;
    else if (cnt == 5'b11111)
        cnt <= 5'b0;
    else
        cnt <= cnt + 1;
end

always @(*) begin
    case (q[9:8])
        2'b00: cod = q; // No control, direct byte
        2'b01: if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011000) cod = {q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]};
               else if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011001) cod = {~q[7], ~q[6], ~q[4], ~q[3], ~q[5], ~q[2], ~q[0], ~q[1]};
               else if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011010) cod = {~q[7] ^ ~q[6] ^ ~q[4] ^ ~q[3] ^ ~q[5] ^ ~q[2] ^ ~q[0] ^ ~q[1]};
               else if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011011) cod = {~q[7] & ~q[6] & ~q[4] & ~q[3] & ~q[5] & ~q[2] & ~q[0] & ~q[1]};
               else begin
                   de <= 1'b1;
                   c <= 2'b00;
                   d <= q[7:0];
               end
        2'b10: if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011000) cod = {~q[7], ~q[6], ~q[4], ~q[3], ~q[5], ~q[2], ~q[0], ~q[1]};
               else if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011001) cod = {~q[7] ^ ~q[6] ^ ~q[4] ^ ~q[3] ^ ~q[5] ^ ~q[2] ^ ~q[0] ^ ~q[1]};
               else if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011010) cod = {~q[7] & ~q[6] & ~q[4] & ~q[3] & ~q[5] & ~q[2] & ~q[0] & ~q[1]};
               else if ({q[7], q[6], q[4], q[3], q[5], q[2], q[0], q[1]} == 8'b01011011) cod = {~q[7] ^ ~q[6] ^ ~q[4] ^ ~q[3] ^ ~q[5] ^ ~q[2] ^ ~q[0] ^ ~q[1]};
               else begin
                   de <= 1'b1;
                   c <= 2'b00;
                   d <= q[7:0];
               end
        default: begin
            de <= 1'b1;
            c <= 2'b00;
            d <= q[7:0];
        end
    endcase
end

always @(posedge clk or posedge rst) begin
    if (rst)
        de <= 1'b0;
        c <= 2'b00;
        d <= 8'b00000000;
    else if (cnt == LATENCIA)
        de <= cod[31];
        c <= {cod[30], cod[29]};
        d <= cod[7:0];
end

endmodule
