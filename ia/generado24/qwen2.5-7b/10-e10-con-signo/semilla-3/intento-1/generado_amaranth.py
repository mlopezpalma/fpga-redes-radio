import math

N = 4
W = 12

def comparador(a, b):
    mask = (1 << W) - 1
    a_sign = (a & mask >> (W-1)) != 0
    b_sign = (b & mask >> (W-1)) != 0
    if a_sign and not b_sign:
        return 1
    elif not a_sign and b_sign:
        return -1
    else:
        a_val = a & mask
        b_val = b & mask
        if a_val > b_val:
            return 1
        elif a_val < b_val:
            return -1
        else:
            return 0

def intercambia(a, b):
    temp = a
    a = b
    b = temp
    return (a, b)

def bitonica_layer(a, b, c, d):
    cmp_ab = comparador(a, b)
    if cmp_ab == -1:
        a, b = intercambia(a, b)
    cmp_cd = comparador(c, d)
    if cmp_cd == -1:
        c, d = intercambia(c, d)
    cmp_ac = comparador(a, c)
    if cmp_ac == 1:
        a, c = intercambia(a, c)
        if cmp_ab == 1:
            b, d = intercambia(b, d)
    return (a, b, c, d)

def bitonica_sort(a):
    layers = [bitonica_layer(*a[i:i+4]) for i in range(0, N-2, 2)]
    if N % 2 == 1:
        layers.append(bitonica_layer(*a[-2], a[-1]))
    return sum(layers, [])

def shift_left(a, n):
    return [bitonic_sort([x << (i * W) for i, x in enumerate(row)]) for row in zip(*[a] * N)]

def shift_right(a, n):
    return [bitonic_sort([x >> (i * W) for i, x in enumerate(row)]) for row in zip(*[a] * N)]

def ordenacion(ent_val, ent, clk, rst, sal_val, sal):
    if rst:
        sal_val = 0
        sal = [0] * N * W
        return

    if not ent_val:
        sal_val = 0
        return

    if clk == 1 and ent_val:
        sal_val = 0
        sal = bitonic_sort([x & ((1 << W) - 1) for x in ent])
        return

    if clk == 2 and ent_val:
        sal_val = 0
        sal = shift_left(sal, 1)
        return

    if clk == 3 and ent_val:
        sal_val = 1
        sal = shift_right(sal, 1)
        return

def verilog_module():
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
            module += f"        temp[{i}] <= 0;\n"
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
            module += f"        sal[{N*W*(i+1)-1}:{N*W*i}] <= 0;\n"
        else:
            module += f"    if (clk == 3'd2 && ent_val)\n"
            module += f"        sal[{N*W*(i+1)-1}:{N*W*i}] <= temp[{i}];\n"
        module += "end\n"

    module += f"endmodule\n"

    return module

print(verilog_module())
