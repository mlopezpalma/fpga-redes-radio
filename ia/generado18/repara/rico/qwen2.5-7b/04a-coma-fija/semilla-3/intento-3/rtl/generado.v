module coma_fija #(parameter WA=16, parameter FA=15, parameter WB=16, parameter FB=15, parameter WO=16, parameter FO=15) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [WA-1:0] a,
    input wire [WB-1:0] b,
    input wire modo,
    input wire sat,
    output reg val_sal,
    output reg [WO-1:0] y,
    output reg desb
);
    reg [WA+WB-1:0] producto;
    reg [FA+FB-FO-1:0] truncado;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0; // Inicializar val_sal a 0
            y <= 0;       // Inicializar y a 0
            desb <= 0;    // Inicializar desb a 0
            producto <= 0; // Inicializar producto a 0
        end else if (val_ent) begin
            producto <= a * b;
            case (modo)
                0: truncado = producto[FA+FB-FO-1:0];
                1: truncado = producto[FA+FB-FO-1:0] + {FA+FB-FO{1'b1}};
                2: begin
                    if ({producto[FA+FB-FO-1], producto[FA+FB-FO-2:0]} >= {(FA+FB-FO){1'b1}}) begin
                        truncado = producto[FA+FB-FO-1:0] + {FA+FB-FO{1'b1}};
                    end else begin
                        truncado = producto[FA+FB-FO-1:0];
                    end
                end
                3: begin
                    if (producto[FA+FB-FO-2:0] > {(FA+FB-FO){1'b1}}) begin
                        truncado = producto[FA+FB-FO-1:0] + {FA+FB-FO{1'b1}};
                    end else if ({producto[FA+FB-FO-1], producto[FA+FB-FO-2:0]} == {(FA+FB-FO){1'b1}}) begin
                        truncado = (producto[FA+FB-FO-1] ? producto[FA+FB-FO-1:0] + {FA+FB-FO{1'b1}} : producto[FA+FB-FO-1:0]);
                    end else begin
                        truncado = producto[FA+FB-FO-1:0];
                    end
                end
            endcase
            if (producto >= (1 << WO) - 1 || producto <= -(1 << WO)) begin
                desb <= 1;
                if (!sat) begin
                    y <= {WO{1'b0}};
                end else if (producto > 0) begin
                    y <= {WO{1'b1}};
                end else begin
                    y <= {WO{1'b0}};
                end
            end else begin
                desb <= 0;
                y <= truncado;
            end
        end
    end

endmodule
