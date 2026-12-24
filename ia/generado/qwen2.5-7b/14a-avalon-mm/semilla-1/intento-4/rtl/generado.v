module divisor_avalon #(W=32) (
    input clk,
    input rst,
    input [3:0] avs_address,
    input avs_read,
    output reg avs_waitrequest,
    input avs_write,
    input [31:0] avs_writedata,
    input [3:0] avs_byteenable,
    output [31:0] avs_readdata
);
    localparam ID = 426784; // 0x14A0_0100 in decimal

    reg [W-1:0] dividendo, divisor, cociente, resto;
    reg [W-1:0] q, r;
    reg [W-1:0] cuenta = W;
    reg por_cero;

    // Combinacional logic for waitrequest
    always_comb begin
        if ((avs_address == 2 || avs_address == 3 || avs_address == 4 || avs_address == 5) && (avs_read || avs_write)) 
            avs_waitrequest = 1;
        else 
            avs_waitrequest = 0;
    end

    // Synchronous logic for state updates
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dividendo <= 0;
            divisor <= 0;
            cociente <= 2**W - 1;
            resto <= 0;
            q <= 0;
            r <= 0;
            cuenta <= W;
            por_cero <= 0;
        end else if (cuenta != 0) begin
            q <= {q[W-2:0], (r << 1) | (q[W-1] & dividendo >> (W - 1))};
            r <= ((r << 1) + q[W-1]) - divisor;
            if (r < 0) r = r + (1 << W);
            cuenta <= cuenta - 1;
        end
    end

    // Synchronous logic for readdata
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cociente <= 0;
            resto <= 0;
            avs_readdata <= ID;
        end else if (cuenta == W + 1 - (avs_address == 4)) begin
            case (avs_address)
                2: dividendo <= {~avs_byteenable[3], avs_writedata};
                3: divisor <= {~avs_byteenable[3], avs_writedata};
                4: cociente <= q;
                5: resto <= r;
                default: avs_readdata <= ID;
            endcase
        end else if (cuenta == W) begin
            case (avs_address)
                2: dividendo <= {~avs_byteenable[3], avs_writedata};
                3: divisor <= {~avs_byteenable[3], avs_writedata};
                default: avs_readdata <= ID;
            endcase
        end
    end

endmodule
