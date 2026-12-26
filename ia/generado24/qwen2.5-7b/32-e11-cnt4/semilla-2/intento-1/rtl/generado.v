module tmds_encoder #(parameter WIDTH = 8) (
    input wire clk,
    input wire rst,
    input wire [WIDTH-1:0] de,
    output reg c[1:0],
    output reg [7:0] d,
    output reg [9:0] q,
    output reg [3:0] parity_reg
);

    reg [9:0] cnt;
    reg [9:0] temp_q;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 10'd0;
            d <= 8'b0;
            c <= 2'b0;
            q <= 10'b0;
            parity_reg <= 4'b0;
        end else if (de & (cnt < WIDTH)) begin
            case(cnt)
                9'd0: begin
                    d <= de[7:0];
                    temp_q <= {q[8], q[9]};
                    c <= 2'b10;
                    cnt <= cnt + 1;
                end
                9'd1: begin
                    d <= de[6:0] || {de[7], de[7]};
                    temp_q <= {q[7], temp_q[8:0]};
                    c <= 2'b01;
                    cnt <= cnt + 1;
                end
                default: begin
                    d <= de[cnt-10'd2] ^ (cnt % 2);
                    temp_q <= {q[cnt-9'd1], temp_q[9:1]};
                    c <= 2'bz;
                    cnt <= cnt + 1;
                end
            endcase
        end else if (de & (cnt == WIDTH)) begin
            q <= temp_q;
            parity_reg <= {parity_reg[3:0], (q[9] ^ q[8])};
            c <= 2'bzz;
            cnt <= 10'd0;
        end
    end

endmodule
