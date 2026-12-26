module am_tres_octavos #(parameter W=16, parameter K=10, parameter F=8) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] i_ent,
    input wire [W-1:0] q_ent,
    output reg val_sal,
    output reg [W+1:0] env_sal,
    output reg [W+3:0] audio
);

reg [W-1:0] abs_i, abs_q;
reg [W-1:0] max_val, min_val;
reg [W+2:0] env;
reg [W+3:0] i_audio, q_audio;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_sal <= 0;
        env_sal <= 0;
        audio <= 0;
    end else if (val_ent) begin
        abs_i <= {W{1'b0}} | i_ent;
        abs_q <= {W{1'b0}} | q_ent;

        max_val <= (abs_i > abs_q) ? abs_i : abs_q;
        min_val <= (abs_i < abs_q) ? abs_i : abs_q;

        env <= {max_val, 2'b0} + ((3 * min_val >> 3) << 1);

        i_audio <= {W{1'b0}} | i_ent;
        q_audio <= {W{1'b0}} | q_ent;

        val_sal <= 1;
    end else begin
        val_sal <= 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        audio <= 0;
    end else if (val_ent) begin
        audio <= (i_audio > q_audio) ? i_audio : q_audio;
    end
end

assign env_sal = env[15:0];

endmodule
