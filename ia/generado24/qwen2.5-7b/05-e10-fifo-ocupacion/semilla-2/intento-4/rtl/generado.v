module fifo_ocupacion #(parameter W=8, AW=4) (
    input wire wclk, wrst,
    input wire esc, din,
    output reg llena,

    input wire rclk, rrst,
    input wire lee,
    output reg dout, valido, vacia,
    output reg [AW-1:0] ocup_l
);
    // Biestables para punteros de escritura y lectura
    reg [AW+1:0] be, ge;
    reg [AW+1:0] bl, gl;

    // Punteros en Gray
    wire [AW:0] gbe, gbl;
    assign gbe = {1'b0, be[AW-1:1]};
    assign gbl = {1'b0, bl[AW-1:1]};

    // Cálculo de la ocupación
    reg [AW+1:0] ocupacion;

    always @(posedge wclk or posedge wrst) begin
        if (wrst)
            be <= 2;
        else if (esc && !llena)
            be <= be + 1;
    end

    assign ge = gray(be);
    assign llena = (ge == gbl ^ {(AW+2){3'b100}});

    always @(posedge rclk or posedge rrst) begin
        if (rrst)
            bl <= 2;
        else if (lee && !vacia)
            bl <= bl + 1;
    end

    assign gl = gray(bl);
    assign vacia = (gl == gbe ^ {(AW+2){3'b100}});
    assign ocupacion = (ge - gl) % (2 << AW);

    // Salida registrada en el dominio de lectura
    always @(posedge rclk or posedge rrst) begin
        if (rrst)
            dout <= 0;
            valido <= 0;
        else if (lee && !vacia) begin
            case (ocupacion)
                2: begin
                    dout <= mem[bl + 1];
                    valido <= 1;
                end
                default: begin
                    dout <= mem[bl];
                    valido <= 1;
                end
                3: begin
                    dout <= mem[bl + 2];
                    valido <= 1;
                end
            endcase
        end else begin
            dout <= 0;
            valido <= 0;
        end
    end

    // Memoria de la FIFO
    reg [W-1:0] mem [0:(1<<AW)-1];

    always @(posedge wclk or posedge wrst) begin
        if (wrst)
            ge2 <= 2;
        else
            case (ge2 - ge)
                1: mem[be] <= din;
            endcase
        ge2, ge1 <= ge, gbe;
    end

    // Pasar de Gray a binario
    integer i;
    always_comb begin
        for (i = 0; i < AW+1; i = i + 1) begin
            if (gbl[i])
                gl[i] = ~gl[i];
            else
                gl[i] = gbl[i];
        end
    end

endmodule
