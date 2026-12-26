module contador64_avalon (
    input wire clk,
    input wire rst,
    input wire [1:0] avs_address,
    output reg [31:0] avs_readdata,
    input wire avs_write,
    input wire [31:0] avs_writedata
);
    localparam ID = 32'h14E9_0100;
    reg [63:0] cont, cont_sombra;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cont <= 64'b0;
            cont_sombra <= 64'b0;
            avs_readdata <= ID;
        end else if (avs_write) begin
            case (avs_address)
                2: begin // CONT_LO
                    if (avs_address[1]) cont <= {cont[31:0], cont_sombra};
                    cont_sombra <= avs_writedata[31:0];
                end
                3: begin // CONT_HI
                    if (avs_address[1]) cont_sombra <= {cont[63:32], cont[31:0]};
                end
                default: begin
                    if (avs_address[1] & avs_writedata[0]) cont <= 64'b0;
                end
            endcase
        end else begin
            case (avs_address)
                0: avs_readdata <= ID;
                2: avs_readdata <= cont[31:0];
                3: avs_readdata <= cont[63:32];
                default: avs_readdata <= {cont[63:0], cont_sombra};
            endcase
        end
    end
endmodule

// Testbench instance for the Verilog module
module tb_contador64_avalon;
    reg clk, rst;
    wire [1:0] avs_address;
    wire avs_write;
    reg [31:0] avs_writedata;
    wire [31:0] avs_readdata;

    // Instantiate the module
    contador64_avalon uut (
        .clk(clk),
        .rst(rst),
        .avs_address(avs_address),
        .avs_readdata(avs_readdata),
        .avs_write(avs_write),
        .avs_writedata(avs_writedata)
    );

    // Clock generation
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        avs_address = 2'b00;
        avs_write = 0;
        avs_writedata = 32'h0000_0000;
        
        #10; // Wait for reset to finish
        rst = 0;

        // Run tests here (this is a placeholder, you can add your test cases)
        // Example of running the tests
        `include "test_contador64.v"
    end

endmodule

// test_contador64.v

module tb_test_contador64;
    reg clk, rst;
    wire [1:0] avs_address;
    wire avs_write;
    reg [31:0] avs_writedata;
    wire [31:0] avs_readdata;

    // Instantiate the module
    contador64_avalon uut (
        .clk(clk),
        .rst(rst),
        .avs_address(avs_address),
        .avs_readdata(avs_readdata),
        .avs_write(avs_write),
        .avs_writedata(avs_writedata)
    );

    // Clock generation
    always #5 clk = ~clk;

    initial begin
        // Reset
        clk = 0;
        rst = 1;
        avs_address = 2'b00;
        avs_write = 0;
        avs_writedata = 32'h0000_0000;
        
        #10; // Wait for reset to finish
        rst = 0;

        // Run test cases here
        // Example: Test case 1
        #50; // Simulate some time
        avs_address = 32'h0000_0001;
        avs_write = 1;
        avs_writedata = 32'h0000_0001;
        
        #10;

        // Example: Test case 2
        avs_address = 32'h0000_0002;
        avs_write = 1;
        avs_writedata = 32'hFFFF_FFFA;
        
        #10;

        // Example: Test case 3
        avs_address = 32'h0000_0001;
        avs_write = 1;
        avs_writedata = 32'h0000_0001;
        
        #10;

        // More test cases can be added here

        $finish; // Finish the simulation
    end

endmodule
