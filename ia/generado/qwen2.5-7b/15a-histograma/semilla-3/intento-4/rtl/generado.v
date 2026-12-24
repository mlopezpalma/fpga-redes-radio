module histograma #(parameter B=10, parameter W=18) (input clk, rst, val, dato, lee, dir, output reg [W-1:0] cuenta, output reg val_cuenta, output reg listo);
    // BRAM inferida para la memoria
    reg [B-1:0] ptr;
    reg [W-1:0] mem [2**B-1:0];
    reg borrando;

    always @(posedge clk) begin
        if (rst) begin
            ptr <= 0;
            borrando <= 1;
            listo <= 0;
            val_cuenta <= 0;
            for (integer i = 0; i < 2**B; i = i + 1) mem[i] <= 0;
        end else if (borrando) begin
            ptr <= ptr + 1;
            if (ptr == 2**B - 1) borrando <= 0;
        end else if (val && listo) begin
            integer addr = dato;
            if (addr < 2**W-1) mem[addr] <= mem[addr] + 1;
            val_cuenta <= mem[dir];
            if (mem[addr] == 2**W - 1) val_cuenta <= 2**W - 1; // Saturación
        end else if (lee && listo) begin
            val_cuenta <= mem[dir];
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) listo <= 0;
        else if (!borrando) listo <= 1;
    end

endmodule
