// 22-e10-dos-canales: como en 22a, con un segundo SDO (D1 de la Pmod AD1)
// leído en los mismos flancos. Lectura de un ADC serie de 12 bits (AD7476A, el de
// la Pmod AD1). CS_N baja y arranca la conversión; 16 ciclos de SCLK; el ADC
// pone el primer bit al bajar CS_N y uno nuevo en cada bajada de SCLK (cuatro
// ceros y los 12 bits, el más significativo primero); aquí se lee SDO justo
// en cada bajada, antes de que cambie.
// SCLK reposa en alto; cada semiperiodo dura DIV ciclos de clk.
module captura_spi (
    input  wire        clk,
    input  wire        rst,
    input  wire        inicia,     // pulso: empieza una conversión si está libre
    input  wire [7:0]  div,        // semiperiodo de SCLK en ciclos (>= 1)
    input  wire        sdo,
    input  wire        sdo1,       // segundo ADC, mismos CS_N y SCLK
    output reg         cs_n,
    output reg         sclk,
    output reg         listo,      // pulso de un ciclo con el dato nuevo
    output wire [11:0] dato,
    output wire [11:0] dato1,
    output wire        ocupado
);
    localparam REPOSO = 2'd0, ALTO = 2'd1, BAJO = 2'd2;
    reg [1:0]  estado;
    reg [7:0]  cnt;
    reg [4:0]  n;                  // bits leídos
    reg [15:0] sr, sr1;
    assign dato = sr[11:0];
    assign dato1 = sr1[11:0];
    assign ocupado = (estado != REPOSO);
    wire fin_semi = (cnt + 8'd1 >= div);
    always @(posedge clk) begin
        listo <= 1'b0;
        if (rst) begin
            estado <= REPOSO; cs_n <= 1'b1; sclk <= 1'b1;
            cnt <= 8'd0; n <= 5'd0; sr <= 16'd0; sr1 <= 16'd0;
        end else case (estado)
            REPOSO: if (inicia) begin
                cs_n <= 1'b0; cnt <= 8'd0; n <= 5'd0; estado <= ALTO;
            end
            ALTO: if (fin_semi) begin
                cnt <= 8'd0;
                if (n == 5'd16) begin          // fin: CS_N sube
                    cs_n <= 1'b1; listo <= 1'b1; estado <= REPOSO;
                end else begin                 // bajada de SCLK: se lee SDO
                    sclk <= 1'b0; estado <= BAJO;
                    sr <= {sr[14:0], sdo}; sr1 <= {sr1[14:0], sdo1};
                    n <= n + 5'd1;
                end
            end else cnt <= cnt + 8'd1;
            default: if (fin_semi) begin       // BAJO: subida de SCLK
                cnt <= 8'd0; sclk <= 1'b1; estado <= ALTO;
            end else cnt <= cnt + 8'd1;
        endcase
    end
endmodule
