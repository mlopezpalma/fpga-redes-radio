module tambor #(parameter W=16, AW=10)(
    input clk,
    input rst,
    input val_ent,
    input pulsa,
    input [AW-1:0] d,
    input [15:0] g,
    output reg val_sal,
    output reg signed [W-1:0] y
);
    reg [AW-1:0] wp;
    reg [W-1:0] mem [2**AW-1:0];
    reg [16:0] cuenta;
    reg [15:0] lfsr;
    reg ant, neg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 0;
            mem <= '{default: 0};
            lfsr <= 4377; // 0xACE1
            ant <= 0;
            cuenta <= 0;
            neg <= 0;
        end else begin
            if (val_ent && (cuenta == 0)) begin
                mem[wp] <= y;
                wp <= wp + 1;
                wp <= wp & (2**AW - 1);
                lfsr <= {lfsr[14:0], !(lfsr[15])};
            end
        end
    end

    always @(posedge clk) begin
        if (!rst && pulsa) begin
            ant <= mem[(wp - d + 2) & (2**AW - 1)];
            neg <= lfsr[0];
            cuenta <= d;
        end else if (cuenta > 0) begin
            cuenta <= cuenta - 1;
        end else if (!rst && val_ent && (cuenta == 0)) begin
            mem[(wp - d + 2) & (2**AW - 1)] <= ant;
        end
    end

    always @(posedge clk) begin
        y <= mem[(wp - d + 1) & (2**AW - 1)];
        val_sal <= 1'b1;
    end
endmodule
