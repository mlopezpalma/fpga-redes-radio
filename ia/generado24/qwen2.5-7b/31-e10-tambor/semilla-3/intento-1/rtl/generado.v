module tambor #(parameter W=16, parameter AW=10)(
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [AW-1:0] d,
    input wire [15:0] g,
    input wire pulsa,
    output reg val_sal,
    output reg signed [W-1:0] y
);
    localparam M = (1 << AW) - 1;
    reg [W-1:0] mem [M];
    reg [AW-1:0] wp, cuenta;
    reg lfsr, ant, ruido, neg;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 0;
            cuenta <= 0;
            lfsr <= 4769; // 0xACE1
            ant <= 0;
            mem <= '{default: 0};
        end else begin
            if (val_ent && wp < M) begin
                mem[wp] <= y;
                wp <= wp + 1;
            end
            ruido <= lfsr >> 16 ? -1 : 0;
            neg <= lfsr & 1;
            lfsr <= {lfsr[15:1], (lfsr[0] ^ ((lfsr[0] & 4769) | (!lfsr[0] & 28672)))[15]};
            if (pulsa || cuenta != 0) begin
                cuenta <= d - 1;
            end else if (cuenta == 0 && wp > 0) begin
                y <= {mem[wp - d], mem[wp - d + 1]} * g + lfsr << 17 >> 16;
                ant <= mem[wp - d];
                wp <= wp - d;
                if (neg) begin
                    y <= -y;
                end
                val_sal <= 1;
                cuenta <= 0;
            end else begin
                val_sal <= 0;
            end
        end
    end
endmodule
