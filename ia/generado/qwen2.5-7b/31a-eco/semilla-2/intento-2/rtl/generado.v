module eco #(parameter W=16, AW=12) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [AW-1:0] d,
    input wire [W-2:0] g,
    output reg y,
    output reg val_sal
);
    parameter WMSB = W - 1;
    parameter AWMSB = AW - 1;

    reg [W-1:0] mem [0:(2**AW)-1];
    reg [AWMSB:0] wp;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 0;
            val_sal <= 0;
        end else if (val_ent) begin
            val_sal <= 0;
            y <= '0;
        end else if ((wp == AWMSB && !val_ent)) begin
            y <= mem[wp - d];
            val_sal <= 1;
            wp <= wp + 1;
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < 2**AW; i = i + 1)
                mem[i] <= '0;
            wp <= 0;
        end else if ((wp == AWMSB && !val_ent)) begin
            mem[wp - d] <= y;
            wp <= wp + 1;
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            val_sal <= 0;
        else if ((wp == AWMSB && !val_ent))
            val_sal <= 1;
    end
endmodule
