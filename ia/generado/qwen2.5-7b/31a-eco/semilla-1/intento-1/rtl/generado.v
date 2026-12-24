module eco #(
    parameter W = 16,
    parameter AW = 12
) (
    input logic clk,
    input logic rst,
    input logic val_ent,
    input logic [W-1:0] x,
    input logic [AW-1:0] d,
    input logic [W-1:0] g,
    output logic [W-1:0] y,
    output logic val_sal
);
    localparam W1 = W - 1;
    localparam Q = {W1{1'b0}}, G = {W1{g[W1]}}, G2 = {W1{g[W1-1]}};
    
    logic [AW-1:0] wp, wp_next;
    logic [W-1:0] mem [0:(1<<AW)-1];
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 0;
            val_sal <= 0;
        end else begin
            if (val_ent) begin
                mem[wp][W1:0] <= x + round(g * mem[(wp - d) % (1<<AW)][W1:0]);
                wp_next <= wp;
            end else if (wp == wp_next) begin
                val_sal <= 1;
                y <= mem[wp];
                wp_next <= (wp + 1) % (1<<AW);
            end else begin
                val_sal <= 0;
                y <= '0;
            end
        end
    end
    
    function automatic logic [W-1:0] round(logic [W-1:0] v);
        if (v[W1] == 1) return v + Q;
        else return v - G2;
    endfunction

endmodule
