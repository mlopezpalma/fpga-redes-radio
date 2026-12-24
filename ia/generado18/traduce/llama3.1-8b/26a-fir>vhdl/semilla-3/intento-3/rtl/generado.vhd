library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity fir_ts is
    Generic (
        N         : integer := 41;              -- tomas
        WX        : integer := 16;              -- bits de la entrada
        WC        : integer := 18;              -- bits de los coeficientes
        FRAC      : integer := 17;              -- bits fraccionarios de c (Q1.17)
        WA        : integer := 34;              -- bits de las sumas (cota L1)
        WO        : integer := 16;              -- bits de la salida
        SIMETRICO : boolean := true;             -- 1: c[k] = c[N-1-k]
        COEF      : string := "fir_coef.hex"    -- N líneas en hexadecimal
    );
    Port (
        clk     : in  STD_LOGIC;
        rst     : in  STD_LOGIC;
        x       : in  SIGNED(WX-1 downto 0);
        x_val   : in  STD_LOGIC;
        y       : out SIGNED(WO-1 downto 0);
        y_val   : out STD_LOGIC
    );
end fir_ts;

architecture Behavioral of fir_ts is

    constant M  : integer := if SIMETRICO then (N + 1) / 2 else N;   -- productos distintos
    constant WP : integer := WX + WC;                       -- bits de un producto

    type coef_t is array (0 to N-1) of SIGNED(WC-1 downto 0);
    signal c : coef_t;

begin

    process(clk)
        variable xr : SIGNED(WX-1 downto 0);          -- etapa 1: entrada, llega a todos
        variable p : SIGNED(M*WP-1 downto 0);                -- etapa 2: productos (DSP)
        variable s : SIGNED(N*WA-1 downto 0);                -- etapa 3: sumas parciales
        variable v1, v2, v3 : boolean;                  -- validez de cada etapa

    begin
        if rising_edge(clk) then
            xr := x;
            if rst = '1' then
                v1 := false;
                v2 := false;
                v3 := false;
                y_val <= '0';
            else
                v1 := x_val;
                v2 := v1 and (not rst);
                v3 := v2 and (not rst);
                y_val <= v3;
            end if;

            for k in 0 to M-1 loop
                p(k*WP + WP-1 downto k*WP) <= xr * c(k);
            end loop;

            for k in 0 to N-1 loop
                local variable J : integer := (k < M) ? k : N - 1 - k;   -- producto compartido

                if k = N - 1 then
                    s(k*WA + WA-1 downto k*WA) <= SIGNED'(0);
                else
                    s(k*WA + WA-1 downto k*WA) <= s((k+1)*WA + WA-1 downto (k+1)*WA);
                end if;

            end loop;

            -- etapa 4: redondeo al más cercano y saturación a WO bits
            variable r, s0 : SIGNED(WA downto 0);

            s0 := SIGNED'(s(N*WA-1 downto WA));
            r := (s0 + (2 ** FRAC)) / (2 ** FRAC);
            if r > (2 ** (WO - 1) - 1) then
                y <= (2 ** (WO - 1) - 1);
            elsif r < -(2 ** (WO - 1)) then
                y <= -(2 ** (WO - 1));
            else
                y <= r(WO-1 downto 0);
            end if;

        end if;
    end process;

begin

    -- Lectura de coeficientes desde archivo .hex
    file COEF_FILE : TEXT read_mode := "COEF";
    variable line_text : LINE;
    begin
        for k in 0 to N-1 loop
            readline(COEF_FILE, line_text);
            c(k) <= SIGNED'(to_signed(unsigned(line_text.all), WC));
        end loop;
    end;

end Behavioral;
