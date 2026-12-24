module neurona(
    input  logic rst,
    input  logic clk,
    output logic val_sal,

    // entradas de la capa anterior
    input  [BX-1:0] x,
    input  [BW-1:0] w,
    input  [BM-1:0] sesgo,

    // salida de la neurona
    output [BX-1:0] y
);

// anchura del acumulador (sin desbordamiento posible)
localparam WA = BX + BW + NLOG + 1;

reg [WA-1:0] acc;
reg [BM-1:0] m0, desp;

wire t, prod;

assign t = {prod[desp-1+:BM]};
assign val_sal = (t == 1'b1);

always @(*)
begin
    if (rst)
        begin
            acc <= 0;
            m0 <= 0;
            desp <= 0;
        end

    else if (clk && rst != 1)
        begin
            // etapa 5: redondeo y recorte
            prod <= (m0[BM-1] ? {acc[WA-1], acc[WA-2:0]} : {acc[WA-2:0], 1'b0});

            // etapa 4: desplazamiento
            t <= (prod >> (desp - 1));

            // etapa 3: producto por m0
            prod <= (m0[BM-1] ? {acc[WA-1], acc[WA-2:0]} : {acc[WA-2:0], 1'b0});

            // etapa 2: acumulador
            if (!rst)
                begin
                    acc <= (sesgo + x * w);
                end

            else
                begin
                    acc <= ((acc >> 1) | (x * w));
                end

        end
end

// multiplexor para seleccionar el valor de sesgo o b
reg [WA-1:0] b;

always @(*)
begin
    if (!rst || clk != 1'b1)
        begin
            b <= {WA{1'b0}};
        end

    else if (clk && rst == 1'b0 && val == 1'b1)
        begin
            b <= sesgo;
        end

    else if (clk && rst == 1'b0 && primero == 1'b1)
        begin
            b <= {WA{1'b0}};
        end
end

// etapa 1: producto x·w
reg [BW-1:0] w_sign;

assign w_sign = ~(|w);

reg [BX-1:0] x_sign, prod_sign;

always @(*)
begin
    if (!rst || clk != 1'b1)
        begin
            x_sign <= {BX{1'b0}};
            prod_sign <= {BW{1'b0}};
        end

    else
        begin
            x_sign <= (x & w_sign);
            prod_sign <= (x * w);
        end
end

// requantización: M = m0·2^-desp
reg [BM-1:0] m0_sign;

always @(*)
begin
    if (!rst || clk != 1'b1)
        begin
            m0_sign <= {BM{1'b0}};
        end

    else
        begin
            m0_sign <= (m0 >> desp);
        end
end

// redondeo y recorte: y = sat(floor(acc*m0/2^desp + 1/2), 0, 2^BX - 1)
reg [BX-1:0] t_sign;

always @(*)
begin
    if (!rst || clk != 1'b1)
        begin
            t_sign <= {BX{1'b0}};
        end

    else
        begin
            t_sign <= ((t + 1) >> 1);
        end
end

assign y = (val_sal == 1'b1) ? t_sign : prod_sign;

endmodule
