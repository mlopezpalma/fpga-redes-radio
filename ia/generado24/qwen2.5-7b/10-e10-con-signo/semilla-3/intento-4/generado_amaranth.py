def verilog_module():
    N = 4
    W = 12

    module = f"module ordenacion (\n"
    module += "    input wire clk,\n"
    module += "    input wire rst,\n"
    module += "    input wire ent_val,\n"
    module += "    input wire [47:0] ent,\n"
    module += "    output reg sal_val,\n"
    module += "    output reg [47:0] sal\n"
    module += ");\n"

    module += f"reg [{N*W-1}:0] temp[{N-1}:0];\n"

    for i in range(N):
        module += f"always @(posedge clk or posedge rst) begin\n"
        if i == 0:
            module += f"    if (rst)\n"
            module += f"        temp[{i}] <= 4'b0;\n"
        else:
            module += f"    else if (temp[{i-1}][{W*(i-1)+2}:{W*(i-1)}] > temp[{i-1}][{W*(i-1)+3}:{W*(i-1)+1}])\n"
            module += f"        temp[{i}] <= {N*i}*4'd10 + 4'd1;\n"
            module += f"    else\n"
            module += f"        temp[{i}] <= {N*i}*4'd10 + 4'd0;\n"
        module += "end\n"

    module += f"always @(posedge clk or posedge rst) begin\n"
    module += "    if (rst)\n"
    module += "        sal_val <= 0;\n"
    module += "    else if (clk == 3'd1 && ent_val)\n"
    module += "        sal_val <= 0;\n"
    module += "    else if (clk == 3'd2 && ent_val)\n"
    module += "        sal_val <= 0;\n"
    module += "    else if (clk == 3'd3 && ent_val)\n"
    module += "        sal_val <= 1;\n"
    module += "end\n"

    for i in range(N):
        module += f"always @(posedge clk or posedge rst) begin\n"
        if i == N-1:
            module += f"    if (rst)\n"
            module += f"        sal[{N*W*(i+1)-1}:{N*W*i}] <= 48'b0;\n"
        else:
            module += f"    if (clk == 3'd2 && ent_val)\n"
            module += f"        sal[{N*W*(i+1)-1}:{N*W*i}] <= temp[{i}];\n"
        module += "end\n"

    module += f"endmodule\n"

    return module

print(verilog_module())
