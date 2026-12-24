module neurona(
    input  logic rst,
    input  logic clk,

    // entradas de la capa anterior
    input  [7:0] x,          // sin signo (8 bits)
    input  [7:0] w_sign,     // con signo (8 bits)

    input  [15:0] sesgo,      // sin signo (16 bits)

    output logic val_sal,

    output [7:0] y
);

// anchura del acumulador (sin desbordamiento posible)
localparam WA = 8 + 8 + 8 + 1; // BX + BW + NLOG + 1

reg [WA-1:0] acc;
reg [15:0] m0, desp;

wire t, prod;

assign t = {prod[desp-1+:16]};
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
            prod <= (m0[15] ? {acc[WA-1], acc[WA-2:0]} : {acc[WA-2:0], 1'b0});

            // etapa 4: desplazamiento
            t <= (prod >> (desp - 1));

            // etapa 3: producto por m0
            prod <= (m0[15] ? {acc[WA-1], acc[WA-2:0]} : {acc[WA-2:0], 1'b0});

            // etapa 2: acumulador
            if (!rst)
                begin
                    acc <= (sesgo + x * w_sign);
                end

            else
                begin
                    acc <= ((acc >> 1) | (x * w_sign));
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
reg [7:0] prod_sign;

assign prod_sign = x * w_sign;

// requantización: M = m0·2^-desp
reg [15:0] m0_sign;

always @(*)
begin
    if (!rst || clk != 1'b1)
        begin
            m0_sign <= {16{1'b0}};
        end

    else
        begin
            m0_sign <= (m0 >> desp);
        end
end

// redondeo y recorte: y = sat(floor(acc*m0/2^desp + 1/2), 0, 2^BX - 1)
reg [7:0] t_sign;

always @(*)
begin
    if (!rst || clk != 1'b1)
        begin
            t_sign <= {8{1'b0}};
        end

    else
        begin
            t_sign <= ((t + 1) >> 1);
        end
end

assign y = (val_sal == 1'b1) ? t_sign : prod_sign;

endmodule
