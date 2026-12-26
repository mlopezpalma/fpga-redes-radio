module estereo_census (
    clk,
    rst,
    val_e,
    sof_e,
    izq_e [7:0],
    der_e [7:0],
    val_s,
    sof_s,
    dentro_s,
    disp_s [DW-1:0],
    coste_s [3:0]
);

parameter ANCHO = 160;
parameter D = 16;
parameter DW = $clog2(D);
parameter WIDTH = ANCHO * D;

input clk;
input rst;
input val_e;
input sof_e;
input [7:0] izq_e;
input [7:0] der_e;
output val_s;
output sof_s;
output dentro_s;
output reg [DW-1:0] disp_s;
output reg [3:0] coste_s;

reg [WIDTH-1:0] centro_izq, centro_der;
reg [WIDTH-1:0] codigos_izq, codigos_der;
reg [2:0][WIDTH-1:0] pc;

always @(posedge clk)
begin
    if (rst)
    begin
        val_s <= 0;
        sof_s <= 0;
        dentro_s <= 0;
        disp_s <= 0;
        coste_s <= 4'b0000;
    end
    else
    begin
        if (val_e)
        begin
            centro_izq <= izq_e[D-1+:D];
            centro_der <= der_e[D-1+:D];

            for (int i = 0; i < D; i++)
                codigos_izq[i] <= {8'b00000000};
            for (int i = 0; i < D; i++)
                codigos_der[i] <= {8'b00000000};

            pc[2] <= centro_izq;
        end
    end
end

always @(posedge clk)
begin
    if (rst)
    begin
        dentro_s <= 0;
        disp_s <= 0;
        coste_s <= 4'b0000;
    end
    else
    begin
        if (val_e && sof_e)
        begin
            for (int i = 0; i < D; i++)
                codigos_izq[i] = {8'b00000000};
            for (int i = 0; i < D; i++)
                codigos_der[i] = {8'b00000000};

            dentro_s <= 1;
        end
    end
end

always @(posedge clk)
begin
    if (rst)
    begin
        disp_s <= 0;
        coste_s <= 4'b0000;
    end
    else
    begin
        if (val_e && sof_e && dentro_s)
        begin
            for (int i = 0; i < D; i++)
                codigos_izq[i] = {8'b00000000};
            for (int i = 0; i < D; i++)
                codigos_der[i] = {8'b00000000};

            for (int r = 0; r < 3; r++)
                for (int q = 0; q < 3; q++)
                    if ((r, q) != (1, 1))
                        begin
                            int idx = r * D + q;
                            codigos_izq[idx] |= centro_izq[idx] < pc[2][idx] ? {8'b00000001} : {8'b00000000};
                            codigos_der[idx] |= centro_der[idx] < pc[2][idx] ? {8'b00000001} : {8'b00000000};
                        end

            for (int i = 0; i < D; i++)
                begin
                    int idx = i;
                    coste_s[i] <= $unsigned(codigos_izq[idx] ^ codigos_der[idx]);
                    disp_s[idx] <= pc[2][idx];
                end
        end
    end
end

always @(posedge clk)
begin
    if (rst)
    begin
        val_s <= 0;
        sof_s <= 0;
    end
    else
    begin
        if (val_e && sof_e && dentro_s)
        begin
            int idx = D - 1;
            val_s <= coste_s[idx] == 4'b0000 ? 1 : 0;

            if (coste_s[idx] != 4'b0000)
                sof_s <= 1;
        end
    end
end

ventana3x3 ventana (
    .clk(clk),
    .rst(rst),
    .izq(izq_e[D-1+:D]),
    .der(der_e[D-1+:D])
);

assign val_s = dentro_s ? coste_s[D-1] : 0;
assign sof_s = dentro_s && (coste_s[D-1] != 4'b0000);
endmodule

module ventana3x3 (
    clk,
    rst,
    izq,
    der
);

parameter ANCHO = 160;
parameter D = 16;

input clk;
input rst;
input [7:0] izq;
input [7:0] der;

reg [2*ANCHO-1:0] ventana;

always @(posedge clk)
begin
    if (rst)
        ventana <= {2*ANCHO{1'b0}};
    else
        begin
            for (int i = 0; i < ANCHO; i++)
                ventana[2*i+D] <= izq[i];
            for (int i = 0; i < D-1; i++)
                ventana[2*i+ANCHO] <= der[D+i];
        end
end

assign ventana = ventana | {2*ANCHO{1'b0}};

endmodule
