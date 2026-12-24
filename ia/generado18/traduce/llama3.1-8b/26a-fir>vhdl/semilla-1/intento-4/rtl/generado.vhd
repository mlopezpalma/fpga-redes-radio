library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity fir_ts is
    Generic (
        N         : natural := 41;              -- tomas
        WX        : natural := 16;              -- bits de la entrada
        WC        : natural := 18;              -- bits de los coeficientes
        FRAC      : natural := 17;              -- bits fraccionarios de c (Q1.17)
        WA        : natural := 34;              -- bits de las sumas (cota L1)
        WO        : natural := 16;              -- bits de la salida
        SIMETRICO : boolean := true;             -- 1: c[k] = c[N-1-k]
        COEF      : string := "fir_coef.hex"   -- N líneas en hexadecimal
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        x       : in signed(WX-1 downto 0);
        x_val   : in STD_LOGIC;
        y       : out signed(WO-1 downto 0);
        y_val   : out STD_LOGIC
    );
end fir_ts;

architecture Behavioral of fir_ts is

    constant M  : natural := if SIMETRICO then (N + 1) / 2 else N;   -- productos distintos
    constant WP : natural := WX + WC;                       -- bits de un producto

    type coeficientes_t is array (0 to N-1) of signed(WC-1 downto 0);
    signal c : coeficientes_t;

begin

    process(clk)
        variable xr      : signed(WX-1 downto 0);          -- etapa 1: entrada, llega a todos
        variable p       : std_logic_vector(M*WP-1 downto 0);   -- etapa 2: productos (DSP)
        variable s       : std_logic_vector(N*WA-1 downto 0);   -- etapa 3: sumas parciales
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
                v2 := v1 and v2;
                v3 := v2 and v3;
                y_val <= v3;
            end if;

            -- lectura de coeficientes del archivo .hex
            file COEF_FILE : text open READ_MODE is COEF;
            for i in 0 to N-1 loop
                readline(COEF_FILE, line);
                read(line, c(i));
            end loop;
            close(COEF_FILE);

            -- etapa 2: productos (DSP)
            for k in 0 to M-1 loop
                p(k*WP + WP-1 downto k*WP) <= xr * c(k);
            end loop;

            -- etapa 3: sumas parciales
            for k in 0 to N-1 loop
                localparam J : natural := if k < M then k else N - 1 - k;
                signal pk   : signed(WA-1 downto 0) := p(J*WP + WP-1 downto J*WP);
                variable sig : signed(WA-1 downto 0);

                if k = N-1 then
                    sig := (others => '0');
                else
                    sig := s((k+1)*WA + WA-1 downto (k+1)*WA);
                end if;

                if rst = '1' then
                    s(k*WA + WA-1 downto k*WA) <= (others => '0');
                elsif v2 then
                    s(k*WA + WA-1 downto k*WA) <= sig + pk;
                end if;
            end loop;

            -- etapa 4: redondeo al más cercano y saturación a WO bits
            variable r : signed(WA+1 downto 0);

            for i in 0 to N-1 loop
                localparam s0 : signed(WA+1 downto 0) := signed(s(i*WA + WA-1 downto i*WA));
                localparam rnd : signed(WA+1 downto 0) := (1 <<< (FRAC - 1));

                r := (s0 + rnd) >>> FRAC;
            end loop;

            if v3 then
                y <= (r > (1 <<< (WO-1)) - 1) ? (others => '0') :
                     (r < -(1 <<< (WO-1))) ? (others => '0') : r(WO-1 downto 0);
            end if;
        end if;
    end process;

end Behavioral;
