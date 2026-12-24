module arbitro #(parameter N=4) (input clk, rst, req[N-1:0], output reg gnt);
    reg [N-1:0] ptr;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ptr <= 0;
            gnt <= 0;
        end else begin
            logic [N-1:0] orden[N-1:0];
            for (integer i = 0; i < N; i = i + 1) begin
                orden[i] = (ptr + i) % N;
            end
            
            integer idx;
            assign idx = ({N{1'b1}} & req)[ptr];
            
            if (!idx) begin
                gnt <= 0;
            end else begin
                for (integer j = 0; j < N; j = j + 1) begin
                    if ((req >> orden[j]) & 1) begin
                        idx = j;
                        break;
                    end
                end
                
                if ($isunknown(idx)) begin
                    gnt <= {N{1'b0}};
                end else begin
                    gnt <= 1 << idx;
                    ptr <= (idx == N - 1) ? 0 : idx + 1;
                end
            end
        end
    end
endmodule

module arbitro_formal #(parameter N=4);
    reg clk, rst;
    wire [N-1:0] req, gnt;

    initial begin
        clk = 0;
        forever #5 clk = ~clk; // Simulación de reloj
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ptr <= 0;
            gnt <= 0;
        end else begin
            logic [N-1:0] orden[N-1:0];
            for (integer i = 0; i < N; i = i + 1) begin
                orden[i] = (ptr + i) % N;
            end
            
            integer idx;
            assign idx = ({N{1'b1}} & req)[ptr];
            
            if (!idx) begin
                gnt <= 0;
            end else begin
                for (integer j = 0; j < N; j = j + 1) begin
                    if ((req >> orden[j]) & 1) begin
                        idx = j;
                        break;
                    end
                end
                
                if ($isunknown(idx)) begin
                    gnt <= {N{1'b0}};
                end else begin
                    gnt <= 1 << idx;
                    ptr <= (idx == N - 1) ? 0 : idx + 1;
                end
            end
        end
    end

    // Pruebas formales
    initial begin
        $assertproperty(a1, @(posedge clk) rst === 0 |-> gnt === 0 & ptr === 0);
        $assertproperty(a2, @(posedge clk) !rst && req === 0 |-> gnt === 0);
        $assertproperty(a3, @(posedge clk) !rst && req[N-1:0] !== 0 |->
            (gnt === (ptr & {N{1'b1}}) || gnt === 0));
        $assertproperty(a4, @(posedge clk) !rst && req[N-1:0] !== 0 |->
            (ptr === (gnt[N-1:0] + 1) % N));

        // Ejecutar pruebas formales
        #2000;
        $finish;
    end

endmodule
