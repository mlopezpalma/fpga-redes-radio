module histograma #(parameter B=10, parameter W=18) (input clk, rst, val, dato, lee, dir, output reg [W-1:0] cuenta, output reg val_cuenta, output reg listo);
    localparam N = 1 << B;
    
    reg [B-1:0] ptr;
    reg [W-1:0] mem [N-1:0];
    reg borrando;
    reg [B-1:0] a1;
    reg v1, r1;
    reg aw, nw, vw;
    wire [W-1:0] q = mem[a1];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ptr <= 0;
            borrando <= 1;
            listo <= 0;
            v1 <= 0;
            r1 <= 0;
            vw <= 0;
            val_cuenta <= 0;
            for (integer i = 0; i < N; i = i + 1) begin
                mem[i] <= 0;
            end
        end else if (borrando == 1) begin
            ptr <= (ptr + 1) % N;
            if (ptr == N - 1) begin
                borrando <= 0;
                listo <= 1;
            end
        end else if (val) begin
            aw <= dato;
            nw <= q;
            vw <= 1;
            // Ensure saturation at MAX value
            mem[dato] <= {W{mem[dato][W-2]} + 1}; 
            v1 <= 1;
        end else if (lee) begin
            r1 <= 1;
            val_cuenta <= r1;
        end else begin
            a1 <= dir;
            v1 <= 0;
            r1 <= 0;
            vw <= 0;
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) listo <= 0;
        else if (!borrando && val_cuenta) listo <= 0;
        else if (val_cuenta) listo <= 1;
    end
    
    assign cuenta = mem[ptr];
endmodule
