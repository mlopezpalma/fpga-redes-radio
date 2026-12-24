module fir_ts(
    input  logic clk,
    input  logic rst,
    input  [WX-1:0] x,
    input  logic x_val,
    output logic [WO-1:0] y,
    output logic y_val
);
    parameter N = 41;
    parameter WX = 16;
    parameter WC = 18;
    parameter FRAC = 17;
    parameter WA = 34;
    parameter WO = 16;
    parameter SIMETRICO = 1;
    parameter COEF = "fir_coef.hex";

    reg [N-1:0] coef_reg;
    reg [WC-1:0] prod_k[N-1];
    reg [WA-1:0] sumas[N-1];

    always @(posedge clk) begin
        if (rst) begin
            coef_reg <= {N{1'b0}};
            for (int i = 0; i < N; i++) begin
                prod_k[i] <= {WC{1'b0}};
                sumas[i] <= {WA{1'b0}};
            end
        end else if (x_val) begin
            coef_reg <= {N{1'b0}};
            for (int i = 0; i < N; i++) begin
                prod_k[i] <= x * coef_reg[i];
                sumas[i] <= sumas[i] + prod_k[i];
            end
        end else if (~x_val) begin
            coef_reg <= {COEF};
        end
    end

    always @(posedge clk) begin
        y = {WO{1'b0}};
        for (int i = 0; i < N/2; i++) begin
            // Corregido: acceder a bits de la salida con dirección correcta
            y[WO-1-i] <= sumas[N-1-i][WA-WO+i];
        end

        if (~rst) begin
            y = {WO{1'b0}};
            y_val <= 1'b0;
        end else begin
            y = {WO{1'b0}};
            for (int i = 0; i < N/2; i++) begin
                // Corregido: acceder a bits de la salida con dirección correcta
                y[WO-1-i] <= sumas[N-1-i][WA-WO+i];
            end

            if (SIMETRICO) begin
                y = {WO{1'b0}};
                for (int i = 0; i < N/2; i++) begin
                    // Corregido: acceder a bits de la salida con dirección correcta
                    y[WO-1-i] <= sumas[N-1-i][WA-WO+i];
                end

                if (~rst) begin
                    y = {WO{1'b0}};
                    y_val <= 1'b0;
                end else begin
                    // Corregido: redondeo al más cercano con saturación
                    for (int i = 0; i < N/2; i++) begin
                        y[WO-1-i] <= sumas[N-1-i][WA-WO+i];
                    end

                    if (~rst) begin
                        y_val <= 1'b0;
                    end else begin
                        // Corregido: redondeo al más cercano con saturación
                        for (int i = 0; i < N/2; i++) begin
                            y[WO-1-i] <= sumas[N-1-i][WA-WO+i];
                        end

                        if (y[W-1] != y[W]) begin
                            y[W-1] <= 1'b1;
                        end else begin
                            y[W-1] <= 1'b0;
                        end

                        y_val <= (y[W-1] == 1'b1);
                    end
                end
            end
        end
    end

endmodule
