module histograma #(
    parameter B = 10,
    parameter W = 18
) (
    input logic clk,
    input logic rst,
    input logic val,
    input logic [B-1:0] dato,
    input logic lee,
    input logic [B-1:0] dir,
    output logic [W-1:0] cuenta,
    output logic val_cuenta,
    output logic listo
);
    localparam N = 1 << B;
    
    logic [W-1:0] mem [N-1:0];
    logic [B-1:0] ptr, a1;
    logic v1, r1, aw, nw, vw;
    logic [W-1:0] q, fwd;
    logic borrando;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            borrando <= 1'b1;
            ptr <= 0;
            listo <= 1'b0;
            v1 <= 1'b0;
            r1 <= 1'b0;
            vw <= 1'b0;
            val_cuenta <= 1'b0;
            for (integer i = 0; i < N; i = i + 1) begin
                mem[i] <= 0;
            end
        end else if (borrando == 1'b1) begin
            ptr <= ptr + 1;
            if (ptr == N - 1) begin
                borrando <= 1'b0;
                listo <= 1'b1;
            end
        end else if (val) begin
            a1 <= dato;
            v1 <= 1'b1;
            r1 <= 0;
            vw <= 1'b1;
            mem[ptr] <= mem[ptr] + 1;
            if (mem[ptr] == {W{1'b1}}) begin
                mem[ptr] <= {W{1'b1}};
            end
        end else if (lee && borrando == 1'b0) begin
            r1 <= 1'b1;
            vw <= 1'b0;
            q <= mem[a1];
        end
    end
    
    always_comb begin
        fwd = v1 & aw & (aw == a1);
        viejo = r1 ? q : {W{1'b0}};
        nuevo = viejo + 1;
        if (borrando) begin
            mem[ptr] <= 0;
        end else begin
            mem[ptr] <= mem[ptr] + 1;
            if (mem[ptr] == {W{1'b1}}) begin
                mem[ptr] <= {W{1'b1}};
            end
        end
        aw = dato;
        nw = mem[ptr];
        vw = v1 & aw & (aw == a1);
        cuenta = viejo;
        val_cuenta = r1;
    end
    
endmodule
