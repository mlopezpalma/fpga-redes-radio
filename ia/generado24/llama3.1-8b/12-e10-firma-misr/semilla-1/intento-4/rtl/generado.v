module carga_misr (
    input logic clk,
    input logic rst,
    output logic [W-1:0] firma,
    output logic fin
);

parameter K = 4;
parameter W = 16;
parameter POLY = 16'hB400;
parameter CICLOS = 300;

logic [K-1:0] l;
logic [K-1:0] a;
logic [W-1:0] x;
logic [W-1:0] m;
logic [31:0] cuenta;

always @(posedge clk) begin
    if (rst) begin
        l <= {<K{1'b1}};
        a <= {<K{1'b0}};
        x <= {<W{1'b0}};
        m <= 0;
        cuenta <= 0;
    end else begin
        // Desplazamiento de Galois
        m <= (m >> 1) ^ ((POLY << (W-1)) | (POLY[0] & (~m[W-2])));
        
        // LFSR
        l <= {l[K-2], l[K-1]};
        
        // Calculo de a y x
        a <= {(a[K-2] + (l[K-2] ^ l[(K-1)%K]))[W-1:0],
             (a[K-3] + (l[K-3] ^ l[(K-2)%K]))[W-1:0],
             (a[K-4] + (l[K-4] ^ l[(K-3)%K]))[W-1:0],
             (a[K-5] + (l[K-5] ^ l[(K-4)%K]))[W-1:0]};
        
        x <= {(x[-2] ^ a[K-2])[W-1:0],
              (x[-3] ^ a[K-3])[W-1:0],
              (x[-4] ^ a[K-4])[W-1:0],
              (x[-5] ^ a[K-5])[W-1:0]};
        
        // Incremento de la cuenta
        cuenta <= cuenta + 1;
    end
end

// Misr
assign firma = m ^ x[W-1];

always_comb begin
    fin = (CICLOS != 0 && cuenta == CICLOS);
end

endmodule
