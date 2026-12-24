module fft #(parameter N = 256, W = 16, ESCALA = -1, INVERSA = 0)(
    input clk,
    input ent_val,
    input [W-1:0] xr_in[N-1],
    input [W-1:0] xi_in[N-1],
    output reg [W-1:0] Xr_out[N-1],
    output reg [W-1:0] Xi_out[N-1]
);
    parameter S = N.bit_length() - 1;

    reg [S:0] etapa;
    wire [W-1:0] xr, xi;
    wire [W-1:0] re, im;

    initial begin
        // Inicializar la variable etapa
        etapa <= 0;
    end

    always @(posedge clk)
        if (ent_val) begin
            for (int i = 0; i < N; i++) begin
                Xr_out[i] <= xr_in[i];
                Xi_out[i] <= xi_in[i];
            end
        end

    assign xr = ent_val ? xr_in[etapa] : 'z;
    assign xi = ent_val ? xi_in[etapa] : 'z;

    always @(posedge clk)
        if (ent_val) begin
            case (etapa)
                0: begin
                    re <= xr + W'('xr);
                    im <= xi + W'('xi);
                    xr <= xr - W'('xr);
                    xi <= xi - W'('xi);
                end
                default: begin
                    parameter D = N >> (etapa + 1);
                    wire [W-1:0] wr, wi;
                    assign wr = {2{giros(D, 18)[0]}};
                    assign wi = {2{giros(D, 18)[1]}};

                    reg [W-1:0] sr, si, dr, di;

                    always @(posedge clk)
                        if (ent_val) begin
                            sr <= re + W'('re);
                            si <= im + W'('im);
                            dr <= re - W'('re);
                            di <= im - W'('im);

                            if (ESCALA_bit(ESCALA, etapa)) begin
                                sr <= sr >> 1;
                                si <= si >> 1;
                                dr <= dr >> 1;
                                di <= di >> 1;

                                if ((sr & 1) & (dr & 1))
                                    sr <= sr + 1;
                            end

                            sr <= sat(sr, W);
                            si <= sat(si, W);
                            dr <= sat(dr, W);
                            di <= sat(di, W);

                            re <= di * wr - dr * wi;
                            im <= dr * wr + di * wi;

                            if (ESCALA_bit(ESCALA, etapa)) begin
                                re <= (re >> 16) + 2**15;
                                im <= (im >> 16) + 2**15;
                            end

                            re <= sat(re, W);
                            im <= sat(im, W);

                        end
                endcase
            end

            if (etapa == S)
                begin
                    reg [N-1:0] rev;

                    always @(posedge clk)
                        if (ent_val) begin
                            for (int i = 0; i < N; i++) begin
                                rev[i] <= int'(f"{i:0{S}b}"[::-1], 2);
                            end

                            Xr_out <= {rev[N-1 downto 1], 1'b0}[W-1:0];
                            Xi_out <= {rev[N-1 downto 1], 1'b0}[W-1:0];

                        end
                end

            etapa <= etapa + 1;

        end

    function [7:0] giros (parameter M, parameter T = 18);
        reg [T-2:0] k;
        for (int i = 0; i < M/2; i++) begin
            k[i] <= int'(2 * np.pi * i / M);
        end

        return {{k[M/2-1][T-3:0], 8'b00000000}, {k[M/2-1][17:10], 8'b00000000}};
    endfunction

    function [7:0] ESCALA_bit (parameter ESCALA, parameter s);
        return (ESCALA < 0) | ((ESCALA >> s) & 1);
    endfunction
endmodule
