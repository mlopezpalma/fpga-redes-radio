module tmds_dec
    #(
     parameter LATENCY = 1
    )
    (
     input wire clk,
     input wire rst,
     input wire [9:0] q,
     output reg de,
     output reg [7:0] d,
     output reg [1:0] c
    );

    reg [31:0] byte;
    reg [1:0] control;
    reg [255:0][7:0] codewords;

    // Load codewords from file (assuming they are in a text file)
    initial begin
        $readmemb("codewords.txt", codewords, 256);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            de <= 0;
            c <= 2'b00;
            d <= 8'h00;
        end else begin
            // Decode logic
            control <= {q[9], q[8]};
            byte <= codewords[q[7:0]];
            if (control == 2'b10) de <= 1;
            else if (control == 2'b01) begin
                d <= byte ^ q[8];
                c <= byte[7:6];
            end else begin
                d <= byte;
                c <= byte[7:6];
            end
        end
    end

endmodule
