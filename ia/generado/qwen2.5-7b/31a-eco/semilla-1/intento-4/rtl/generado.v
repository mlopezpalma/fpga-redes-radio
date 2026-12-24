module eco #(
    parameter W = 16,
    parameter AW = 12
) (
    input logic clk,
    input logic rst,
    input logic val_ent,
    input logic [W-1:0] x,
    input logic [AW-1:0] d,
    input logic [W-1:0] g_in,
    output logic [W-1:0] y,
    output logic val_sal
);
    localparam W1 = W - 1;

    // Redondeo al más cercano (empates hacia arriba)
    function automatic logic [W-1:0] round(logic [W-1:0] v, logic g[W1:0]);
        if (v[W1]) return v + {W1{g[W1]}};
        else return v - {W1{~g[0]}};
    endfunction

    // Memoria para el desplazamiento circular
    logic [AW-1:0] wp, wp_next;
    logic [W-1:0] mem [0:(1<<AW)-1];
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 0;
            val_sal <= 0;
        end else begin
            if (val_ent) begin
                logic [W-1:0] temp;
                temp = x + round(mem[(wp - d) % (1<<AW)][W1:0], g_in[W1:0]);
                mem[wp][W1:0] <= round(temp, g_in[W1]);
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

endmodule
