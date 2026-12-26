module mac_seg #(parameter NLOG=10, parameter G=7, parameter WA=16+NLOG) (input clk, input rst, input val, input [7:0] primero, input [7:0] ultimo, input [7:0] a, input [7:0][7:0] w1, input [7:0][7:0] w2, input [4:0] desp, output reg [7:0] relu, output reg [7:0] y1, y2, output reg [WA-1:0] acc1, acc2, output reg val_sal);
    reg [26:0] k;
    reg [35:0] p;
    reg [18:0] s1, s2;
    reg [7:0] r1, r2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            y1 <= 0; y2 <= 0;
            acc1 <= 0; acc2 <= 0;
            r1 <= 0; r2 <= 0;
            relu <= 0;
        end else if (val) begin
            k = w1[primero] << 18 | w2[primero];
            p = {k, a};
            s1 = p[35:19]; 
            s2 = p[18];
            acc1 <= acc1 + s1; 
            acc2 <= acc2 + s2;
            if (primero + G < ultimo) begin
                k = w1[primero+1] << 18 | w2[primero+1];
                p = {k, a};
                s1 = p[35:19]; 
                s2 = p[18];
                acc1 <= acc1 + s1; 
                acc2 <= acc2 + s2;
            end
            r1 = (acc1 + 2**(desp-1)) >> desp;
            r2 = (acc2 + 2**(desp-1)) >> desp;
            y1 <= {r1[7], r1[6:0]};
            y2 <= {r2[7], r2[6:0]};
            val_sal <= 1;
        end
    end

    always @(posedge clk) begin
        if (~rst && val) begin
            relu <= (y1 > 0) ? y1 : 0;
        end
    end
endmodule
