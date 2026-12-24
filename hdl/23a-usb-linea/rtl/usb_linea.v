// Capa de línea de USB de velocidad completa (12 Mb/s) sin PHY externo.
// Reloj de 48 MHz: el emisor saca un bit cada 4 ciclos; el receptor muestrea
// 4 veces por bit y se recoloca en cada cambio de la línea. SYNC, relleno de
// bits, NRZI, EOP y CRC5/CRC16, como el modelo bit a bit de modelo.py.
module usb_linea #(
    parameter S = 2               // muestra del receptor: S ciclos tras un cambio
) (
    input  wire       clk,        // 48 MHz
    input  wire       rst,
    // emisor: un byte por tx_listo; tx_crc16 con el primero añade el CRC16
    input  wire       tx_val,
    input  wire [7:0] tx_dato,
    input  wire       tx_ultimo,
    input  wire       tx_crc16,
    output wire       tx_listo,
    output wire       dp_o,
    output wire       dn_o,
    output wire       oe,         // 1: la FPGA conduce D+ y D−
    // receptor
    input  wire       dp_i,
    input  wire       dn_i,
    output wire       rx_val,
    output wire [7:0] rx_dato,
    output wire       rx_activo,
    output wire       rx_fin,     // pulso en el EOP, con las tres marcas
    output wire       rx_crc16_ok,
    output wire       rx_crc5_ok,
    output wire       rx_err      // relleno roto o EOP fuera de un byte
);
    reg [1:0] div;                // un pulso de bit cada 4 ciclos
    always @(posedge clk)
        div <= rst ? 2'd0 : div + 2'd1;

    reg [1:0] sp, sn;             // sincronizador de dos etapas
    always @(posedge clk) begin
        sp <= {sp[0], dp_i};
        sn <= {sn[0], dn_i};
    end

    usb_tx emisor (.clk(clk), .rst(rst), .ce(div == 2'd3), .tx_val(tx_val),
        .tx_dato(tx_dato), .tx_ultimo(tx_ultimo), .tx_crc16(tx_crc16),
        .tx_listo(tx_listo), .dp(dp_o), .dn(dn_o), .oe(oe));

    usb_rx #(.S(S)) receptor (.clk(clk), .rst(rst), .dp(sp[1]), .dn(sn[1]),
        .rx_val(rx_val), .rx_dato(rx_dato), .rx_activo(rx_activo),
        .rx_fin(rx_fin), .rx_crc16_ok(rx_crc16_ok), .rx_crc5_ok(rx_crc5_ok),
        .rx_err(rx_err));
endmodule

// Un paso del CRC reflejado: entra el bit b (el que va primero en la línea)
module usb_crc_paso #(parameter W = 16, parameter [W-1:0] POLI_R = 16'hA001) (
    input  wire [W-1:0] s,
    input  wire         b,
    output wire [W-1:0] sig
);
    assign sig = (s >> 1) ^ ((s[0] ^ b) ? POLI_R : {W{1'b0}});
endmodule

module usb_tx (
    input  wire       clk,
    input  wire       rst,
    input  wire       ce,
    input  wire       tx_val,
    input  wire [7:0] tx_dato,
    input  wire       tx_ultimo,
    input  wire       tx_crc16,
    output reg        tx_listo,
    output wire       dp,
    output wire       dn,
    output reg        oe
);
    localparam REPOSO = 3'd0, SYNC = 3'd1, DATOS = 3'd2, CRC = 3'd3,
               EOP1 = 3'd4, EOP2 = 3'd5, FINJ = 3'd6, SUELTA = 3'd7;
    reg  [2:0]  est;
    reg  [15:0] sh;               // bits por enviar, el 0 primero
    reg  [3:0]  nbit;             // bits enviados del byte o del CRC
    reg  [2:0]  unos;             // unos seguidos (para el relleno)
    reg         ult, con_crc, es_pid, j, se0;
    reg  [15:0] crc;
    wire [15:0] crc_sig;
    wire        b = sh[0];
    wire        rellena = (unos == 3'd6);

    usb_crc_paso paso (.s(crc), .b(b), .sig(crc_sig));

    assign dp = j & ~se0;         // J = (1, 0), K = (0, 1), SE0 = (0, 0)
    assign dn = ~j & ~se0;

    always @(posedge clk) begin
        tx_listo <= 1'b0;
        if (rst) begin
            est <= REPOSO; oe <= 1'b0; j <= 1'b1; se0 <= 1'b0;
            unos <= 3'd0; nbit <= 4'd0;
        end else if (est == REPOSO) begin
            if (tx_val && ce) begin       // empieza el SYNC: 0x80
                sh <= 16'h0080; nbit <= 4'd0; unos <= 3'd0;
                con_crc <= tx_crc16; est <= SYNC;
            end
        end else if (ce) begin
            if (rellena && est <= EOP1) begin
                j <= ~j;                  // el cero de relleno cambia la línea
                unos <= 3'd0;
                oe <= 1'b1;
            end else case (est)
                SYNC, DATOS, CRC: begin
                    oe <= 1'b1;
                    if (!b) j <= ~j;      // NRZI: un 0 cambia, un 1 no
                    unos <= b ? unos + 3'd1 : 3'd0;
                    sh <= sh >> 1;
                    nbit <= nbit + 4'd1;
                    if (est == DATOS && !es_pid)
                        crc <= crc_sig;
                    if (est != CRC && nbit == 4'd7) begin
                        nbit <= 4'd0;
                        if (est == DATOS && ult) begin
                            if (con_crc) begin
                                est <= CRC;
                                sh <= es_pid ? 16'h0000 : ~crc_sig;
                            end else
                                est <= EOP1;
                        end else if (tx_val) begin
                            sh <= {8'h00, tx_dato};
                            tx_listo <= 1'b1;
                            ult <= tx_ultimo;
                            es_pid <= (est == SYNC);
                            if (est == SYNC) crc <= 16'hFFFF;
                            est <= DATOS;
                        end else
                            est <= EOP1;  // sin dato: se cierra el paquete
                    end else if (est == CRC && nbit == 4'd15)
                        est <= EOP1;
                end
                EOP1: begin se0 <= 1'b1; est <= EOP2; end    // SE0, dos bits
                EOP2: est <= FINJ;
                FINJ: begin se0 <= 1'b0; j <= 1'b1; est <= SUELTA; end  // J
                default: begin oe <= 1'b0; unos <= 3'd0; est <= REPOSO; end
            endcase
        end
    end
endmodule

module usb_rx #(parameter S = 2) (
    input  wire       clk,
    input  wire       rst,
    input  wire       dp,
    input  wire       dn,
    output reg        rx_val,
    output reg  [7:0] rx_dato,
    output reg        rx_activo,
    output reg        rx_fin,
    output reg        rx_crc16_ok,
    output reg        rx_crc5_ok,
    output reg        rx_err
);
    localparam [15:0] RES16 = 16'hB001;   // residuos en el registro reflejado
    localparam [4:0]  RES5  = 5'b00110;
    localparam BUSCA = 2'd0, DATOS = 2'd1, FINAL = 2'd2;
    wire [1:0]  e = {dp, dn};            // 10 = J, 01 = K, 00 = SE0
    reg  [1:0]  e_ant, previo;
    reg  [1:0]  fase, est;
    reg  [2:0]  unos, ceros, nbit;
    reg         primero, err;
    reg  [7:0]  sh;
    reg  [15:0] c16;
    reg  [4:0]  c5;
    wire        muestra = (fase == S) && (e == e_ant);  // no en el ciclo del cambio
    wire        bit_ = (e == previo);    // NRZI: igual que el anterior = 1
    wire [15:0] c16_sig;
    wire [4:0]  c5_sig;

    usb_crc_paso #(.W(16), .POLI_R(16'hA001)) p16 (.s(c16), .b(bit_),
        .sig(c16_sig));
    usb_crc_paso #(.W(5), .POLI_R(5'h14)) p5 (.s(c5), .b(bit_), .sig(c5_sig));

    always @(posedge clk) begin
        rx_val <= 1'b0;
        rx_fin <= 1'b0;
        e_ant <= e;
        fase <= (e != e_ant) ? 2'd1 : fase + 2'd1;   // cada cambio recoloca la fase
        if (rst) begin
            est <= BUSCA; previo <= 2'b10; ceros <= 3'd0; rx_activo <= 1'b0;
            fase <= 2'd0; e_ant <= 2'b10;
        end else if (muestra) begin
            case (est)
                BUSCA: if (e != 2'b00) begin
                    previo <= e;
                    if (!bit_)
                        ceros <= (ceros == 3'd7) ? ceros : ceros + 3'd1;
                    else if (ceros >= 3'd3) begin   // el 1 que cierra el SYNC
                        est <= DATOS; rx_activo <= 1'b1;
                        unos <= 3'd1; nbit <= 3'd0; primero <= 1'b1; err <= 1'b0;
                        c16 <= 16'hFFFF; c5 <= 5'h1F; ceros <= 3'd0;
                    end else
                        ceros <= 3'd0;
                end
                DATOS: if (e == 2'b00) begin       // EOP
                    rx_fin <= 1'b1; rx_activo <= 1'b0;
                    rx_err <= err | (nbit != 3'd0);
                    rx_crc16_ok <= (c16 == RES16);
                    rx_crc5_ok <= (c5 == RES5);
                    est <= FINAL;
                end else begin
                    previo <= e;
                    if (unos == 3'd6) begin           // bit de relleno: se quita
                        unos <= 3'd0;
                        if (bit_) err <= 1'b1;       // siete unos: error
                    end else begin
                        unos <= bit_ ? unos + 3'd1 : 3'd0;
                        sh <= {bit_, sh[7:1]};
                        nbit <= nbit + 3'd1;
                        if (!primero) begin
                            c16 <= c16_sig;
                            c5 <= c5_sig;
                        end
                        if (nbit == 3'd7) begin
                            rx_val <= 1'b1;
                            rx_dato <= {bit_, sh[7:1]};
                            primero <= 1'b0;
                        end
                    end
                end
                default: if (e == 2'b10) begin     // vuelta al reposo J
                    previo <= 2'b10; est <= BUSCA; ceros <= 3'd0;
                end
            endcase
        end
    end
endmodule
