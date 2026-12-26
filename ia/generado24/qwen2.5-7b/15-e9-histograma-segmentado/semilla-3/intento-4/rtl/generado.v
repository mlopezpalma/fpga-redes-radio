module histograma #(parameter B=10, parameter W=18) (input clk, rst, val, dato, lee, dir, output reg [W-1:0] cuenta, output reg val_cuenta, output reg listo);
    reg [B-1:0] ptr;
    reg borrando;
    reg [B-1:0] a1, v1, r1, a2, v2, r2, aw, nw;
    reg vw, c2;
    reg [W-1:0] q, mem [2**B-1:0];
    
    always @(posedge clk) begin
        if (rst) begin
            borrando <= 1'b1;
            ptr <= 0;
            listo <= 1'b0;
            val_cuenta <= 0;
            c2 <= 0;
            q <= 0;
            mem <= '{default: 0};
        end else if (borrando) begin
            ptr <= ptr + 1;
            if (ptr == 2**B - 1) begin
                borrando <= 1'b0;
                listo <= 1'b1;
            end
        end else begin
            a1 <= dato;
            v1 <= val & listo;
            r1 <= dir;
            
            if (val & listo) begin
                aw <= ptr;
                nw <= q;
                vw <= 1;
                c2 <= mem[ptr];
            end
            
            a2 <= a1;
            v2 <= v1;
            r2 <= r1;
            
            if (lee & ~val & listo) begin
                q <= mem[dir];
                c2 <= mem[dir];
            end else begin
                c2 <= 0;
            end
            
            if (mem[dir] == 2**W - 1) begin
                val_cuenta <= val_cuenta + 1;
                c2 <= 0;
            end
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cuenta <= 0;
        end else if (ptr == 0 && borrando == 0 && listo == 1) begin
            case (dir)
                0: begin
                    c2 <= mem[ptr];
                    case (dir)
                        0: begin
                            cuenta <= c2;
                        end
                        default: ;
                    endcase
                end
                default: ;
            endcase
        end else if (borrando == 1) begin
            ptr <= ptr + 1;
            if (ptr == 2**B - 1) begin
                borrando <= 0;
                listo <= 1;
            end
        end
    end
endmodule
