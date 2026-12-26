module tambor #(parameter W=16, parameter AW=10)
    (input wire clk, input wire rst, input wire val_ent, input wire [AW-1:0] d, input wire [15:0] g,
     input wire pulsa, output reg val_sal, output reg signed [W-1:0] y);
    
    reg [30:0] mem;
    reg [9:0] wp, cuenta;
    reg [15:0] lfsr;
    reg ant;
    parameter M = (1 << AW) - 1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 31'd0;
            cuenta <= 16'd0;
            mem <= 32'd0;
            lfsr <= 16'dACE1;
            ant <= 1'b0;
            val_sal <= 1'bx;
            y <= {W{1'b0}};
        end else if (val_ent) begin
            reg [15:0] p, q, ruido;
            reg neg;
            int i;

            q = mem[(wp - d + 1) & M];
            if (pulsa || cuenta != 0) begin
                cuenta <= d - 1;
            end else if (cuenta == 0) begin
                cuenta <= 0;
            end

            ruido = lfsr >> 1;
            neg = lfsr[15];
            lfsr <= {lfsr[14:0], neg ^ 16'dB400};

            p = (q + ant) * g;
            mem[wp] <= y;
            wp <= (wp + 1) & M;

            if (cuenta != 0) begin
                val_sal <= 1'b1;
                y <= ruido;
            end else begin
                val_sal <= 1'bx;
                y <= {W{1'b0}};
            end

            ant <= q;
        end
    end
endmodule
