module eco #(parameter W=16, AW=12) (
    input clk,
    input rst,
    input val_ent,
    input [W-1:0] x,
    input [AW-1:0] d,
    input [W-1:0] g,
    output reg [W-1:0] y,
    output reg val_sal
);
    localparam WMSB = W - 1;
    localparam AWMSB = AW - 1;

    reg [AW-1:0] wp;
    reg [W-1:0] mem [2**AW-1:0];

    always @(posedge clk) begin
        if (rst) begin
            wp <= 0;
            val_sal <= 0;
            y <= 0;
        end else if (val_ent) begin
            if (wp < 2**AW-1) begin
                mem[wp] <= x + round(g * mem[(wp - d) & (2**AW-1)] >> WMSB);
                wp <= wp + 1;
                val_sal <= 0;
            end else begin
                wp <= wp;
                y <= mem[wp - d & (2**AW-1)];
                if (wp == 2**AW-1) begin
                    wp <= 0;
                    val_sal <= 1;
                end else begin
                    val_sal <= 0;
                end
            end
        end else if (val_sal && wp > 0) begin
            y <= mem[wp - d & (2**AW-1)];
            wp <= wp - 1;
            val_sal <= 0;
        end
    end

    always @(posedge clk) begin
        reg [W-1:0] rounded_g_mem;
        if ((mem[(wp - d) & (2**AW-1)] >> WMSB) >= (1 << (WMSB - 1))) begin
            rounded_g_mem = mem[(wp - d) & (2**AW-1)] + (1 << WMSB);
        end else begin
            rounded_g_mem = mem[(wp - d) & (2**AW-1)];
        end
        y <= x + rounded_g_mem >> WMSB;
    end

endmodule
