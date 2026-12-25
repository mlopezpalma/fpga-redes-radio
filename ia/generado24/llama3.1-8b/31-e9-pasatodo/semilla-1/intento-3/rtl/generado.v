module pasatodo (
    input clk,
    input rst,
    input [15:0] x,
    input [11:0] d,
    input signed [15:0] g,
    output reg signed [15:0] val_ent,
    output signed [15:0] y,
    output val_sal
);

parameter W = 16;
parameter AW = 12;

reg signed [W-1:0] v_reg;
reg signed [W-1:0] q_reg;
reg [AW-1:0] wp_reg;
reg muestra_necesario;

always @(posedge clk) begin
    if (rst) begin
        v_reg <= 0;
        q_reg <= 0;
        wp_reg <= 0;
        muestra_necesario <= 0;
    end else begin
        if (muestra_necesario) begin
            val_ent <= sat(x + rnd(q_reg * g, W), W);
            y <= sat(q_reg - rnd(v_reg * g, W), W);
            wp_reg <= (wp_reg + 1) % (1 << AW);
            muestra_necesario <= 0;
        end else begin
            v_reg <= val_ent;
            q_reg <= v_reg;
            wp_reg <= d;
            muestra_necesario <= 1;
        end
    end
end

always @(posedge clk) begin
    if (rst) begin
        val_sal <= 0;
    end else begin
        val_sal <= muestra_necesario;
    end
end

function signed [W-1:0] rnd;
input signed [W-1:0] p;
input W;
begin
    rnd = $signed((p + (1 << (W - 2))) >> (W - 1));
end

function signed [W-1:0] sat;
input signed [W-1:0] v;
input W;
begin
    if(v > (1 << (W - 1)) - 1) begin
        sat = (1 << (W - 1)) - 1;
    end else if (v < -(1 << (W - 1))) begin
        sat = -(1 << (W - 1));
    end else begin
        sat = v;
    end
end

endmodule
