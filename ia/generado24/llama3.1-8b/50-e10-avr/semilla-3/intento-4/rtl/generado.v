module avr(
    input clk,
    input rst,
    input [111:0] msg,
    input largo,
    input val,
    output listo,
    output reg [7:0] dato,
    output reg dato_val,
    input dato_listo
);

reg [3:0] estado;
reg [28:0] texto;

always @(posedge clk)
begin
    if (rst) begin
        estado <= 4'b0000;
        dato_val <= 1'b0;
        listo <= 1'b0;
    end else begin
        case (estado)
            4'h0:
                begin
                    if (val && !dato_listo) begin
                        texto <= msg[111:84];
                        estado <= 4'h1;
                    end
                end
            4'h1:
                begin
                    dato_val <= 1'b1;
                    dato <= texto[28:21];
                    texto <= {texto[27:0], msg[83:76]};
                    if (texto[29] == 'A') estado <= 4'h2;
                    else estado <= 4'h3;
                end
            4'h2:
                begin
                    dato_val <= 1'b1;
                    dato <= texto[28:21];
                    dato_listo <= 1'b1;
                    listo <= 1'b1;
                    stato <= 4'h0;
                end
            4'h3:
                begin
                    dato <= '0;
                    dato_listo <= 1'b1;
                    listo <= 1'b1;
                    texto <= {texto[27:0], msg[83:76]};
                    estado <= 4'h0;
                end
        endcase
    end
end

always @(posedge clk)
begin
    if (largo) begin
        texto <= {28{msg[111:84]}};
    end else begin
        texto <= {14{msg[111:98]}};
    end
end
