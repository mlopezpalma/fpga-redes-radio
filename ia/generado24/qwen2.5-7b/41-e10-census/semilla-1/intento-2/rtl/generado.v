module estereo_census #(
    parameter ANCHO=160,
    parameter D=8
) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire [7:0] izq_e,
    input wire [7:0] der_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro_s,
    output reg [D-1:0] disp_s,
    output reg [3:0] coste_s
);

    localparam DW = $clog2(D);

    // Función para generar el código census
    function integer census_code(input [7:0] pixel, input [2:0][2:0] neighbors);
        integer code;
        code = 0;
        for (integer r=1; r<=2; r=r+1) begin
            for (integer c=1; c<=2; c=c+1) begin
                if (!(r==1 && c==1)) begin
                    if (neighbors[r-1][c-1] < pixel) begin
                        code = code | 1 << ((3-(r+c)));
                    end
                end
            end
        end
        return code;
    endfunction

    // Función para calcular el coste
    function integer cost_function(input [7:0] izq, input [7:0] der);
        integer cost, i;
        cost = 4'b0000;
        for (i=0; i<D; i=i+1) begin
            if ((izq ^ (der << i)) == census_code(der, {(3{1'b0)}}, {2{1'b0}}, {2{1'b0}})) begin
                cost = i;
                break;
            end
        end
        return cost;
    endfunction

    reg [2:0][2:0] neighbors;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro_s <= 0;
            disp_s <= 0;
            coste_s <= 4'b0000;
        end else if (val_e) begin
            neighbors[1][1] <= izq_e;
            for (integer r=2; r<=3; r=r+1) begin
                for (integer c=2; c<=3; c=c+1) begin
                    neighbors[r-1][c-1] <= der_e;
                end
            end

            if (({izq_e, {3{1'b0}}})[9:8] == 2'd2 && ({izq_e, {3{1'b0}}})[7:6] >= D+1) begin
                val_s <= 1;
                sof_s <= 1;
                dentro_s <= 1;
                disp_s <= DW;
                
                coste_s <= cost_function(izq_e, der_e);
            end else begin
                val_s <= 0;
                sof_s <= 0;
                dentro_s <= 0;
                disp_s <= 0;
                coste_s <= 4'b0000;
            end
        end
    end

endmodule
