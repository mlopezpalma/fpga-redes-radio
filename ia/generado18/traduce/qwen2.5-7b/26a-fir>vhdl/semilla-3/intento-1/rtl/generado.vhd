library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity fir_ts is
    generic (
        N         : integer := 41; 
        WX        : integer := 16; 
        WC        : integer := 18; 
        FRAC      : integer := 17; 
        WA        : integer := 34; 
        WO        : integer := 16; 
        SIMETRICO : integer := 1;
        COEF_FILE : string := "fir_coef.hex"
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        x   : in signed(WX-1 downto 0);
        x_val : in std_logic;
        y   : out signed(WO-1 downto 0);
        y_val : out std_logic
    );
end fir_ts;

architecture Behavioral of fir_ts is
    constant M  : integer := SIMETRICO ? (N + 1) / 2 : N;   
    constant WP : integer := WX + WC;                      

    signal c     : signed(WC-1 downto 0)(0 to N-1);
    signal xr    : signed(WX-1 downto 0);
    signal p     : signed(WP-1 downto 0)(0 to M-1);
    signal s     : signed(WA-1 downto 0)(0 to N-1);
    signal v1, v2, v3 : std_logic;

begin
    -- Leer los coeficientes desde el archivo hex
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                for i in 0 to N-1 loop
                    c(i) <= (others => '0');
                end loop;
            else
                readmemh(COEF_FILE, c);
            end if;
        end if;
    end process;

    -- Etapa 2: productos
    gen_mul: for k in 0 to M-1 generate
        p(k) <= xr * c(k) when rising_edge(clk);
    end generate;

    -- Etapa 3: sumas parciales
    gen_suma: for k in 0 to N-1 generate
        constant J : integer := (k < M) ? k : N - 1 - k;   -- producto compartido
        signal pk : signed(WA-1 downto 0);
        signal sig : signed(WA-1 downto 0);

        begin
            if k = N - 1 then
                pk <= (others => '0');
            else
                pk <= s((k+1)*WA + WA-1 downto (k+1)*WA) when rising_edge(clk);
            end if;

            sig <= (others => '0') when rising_edge(clk);

            process(rst, v2)
            begin
                if rst = '1' then
                    s(k*WA + WA-1 downto k*WA) <= (others => '0');
                elsif v2 = '1' then
                    s(k*WA + WA-1 downto k*WA) <= sig + pk;
                end if;
            end process;
        end generate;

    -- Etapa 4: redondeo y saturación
    s0 : signed(WA+1 downto 0) := signed(s(0)) when rising_edge(clk);
    rnd : signed(WA+1 downto 0) := (others => '1') <<< (FRAC - 1);
    r   : signed(WA+1 downto 0) := s0 + rnd;
    
    y <= to_signed(resize(signed(r(2*WO-1 downto WO)), WO), WO) when rising_edge(clk);

    process(clk)
    begin
        if rising_edge(clk) then
            xr <= x;
            v1 <= x_val;
            v2 <= v1; -- Assuming v1 is always valid after the first cycle
            v3 <= v2; -- Assuming v2 is always valid after the first cycle

            y_val <= '0';
            if (v3 = '1') then
                if r(2*WO) = '1' then
                    y <= to_signed(to_integer(unsigned(YMAX)), WO);
                elsif r(2*WO) = '0' and r(WO+FRAC-1) = '1' then
                    y <= to_signed(to_integer(unsigned(YMIN)), WO);
                else
                    y <= to_signed(resize(signed(r(WO-1 downto 0)), WO), WO);
                end if;
            end if;
        end if;
    end process;

end Behavioral;
