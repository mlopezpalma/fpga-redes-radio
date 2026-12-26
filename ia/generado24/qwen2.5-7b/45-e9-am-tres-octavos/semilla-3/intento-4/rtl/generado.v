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

reg [W-1:0] v_reg;
wire [W+1:0] env = max(abs(i_ent), abs(q_ent)) + (3 * min(abs(i_ent), abs(q_ent))) >> 3;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_sal <= 0;
        v_reg <= 0;
        audio <= 4'b0; // Inicializar audio con valor cero
    end else if (val_ent) begin
        reg [W+1:0] e;
        e = env;
        v_reg <= v_reg - (v_reg >> K) + ((e - v_reg >> K) << F);
        val_sal <= 1;
        env_sal <= e;
        audio <= {2{1'b0}}, i_ent, q_ent; // Simulación de audio con signo W+3 bits
    end else begin
        val_sal <= 0;
    end
end

endmodule
