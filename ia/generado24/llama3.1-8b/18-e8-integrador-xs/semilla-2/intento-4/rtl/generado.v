module integrador_xs #(parameter W = 16, parameter A = 20) (
    input clk,
    input rst_sync,
    input signed [W-1:0] x,
    input x_val,
    input resta,

    output signed [A-1:0] y,
    output sat
);

reg signed [(W+1):0] xs;     // ±x registrado para sacar la negación del lazo

always @ (posedge clk)
begin
    if (rst_sync)
        begin
            xs <= 0;
            y <= 0;
            sat <= 0;
        end
    else
        begin
            if (x_val)
                begin
                    xs <= -x;
                    {y, sat} <= {0, 0};
                end
            else
                begin
                    if (resta)
                        xs <= x;
                    else
                        xs <= -x;

                    case ({xs[W+:1], xs[0]})
                        2'b00: // 0
                            {y, sat} <= {0, 0};
                        2'b01: // +1
                            begin
                                if (|{y[A-1:0]}) y <= y + x;
                                else sat <= 1;
                            end
                        2'b10: // -1
                            begin
                                if (|{y[A-1:0]}) y <= y - x;
                                else sat <= 1;
                            end
                        default: // ±2^W (o más)
                            {y, sat} <= {(1 << A) - 1, 1};
                    endcase
                end
        end
end

always @ (posedge clk)
begin
    if (~rst_sync)
        begin
            xs[W+:0] = ~xs[0]?{~xs[W-1:0], xs[W+:1]}:{0, xs[W+:1]};
        end
end
