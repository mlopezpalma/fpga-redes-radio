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
        COEF      : string := "fir_coef.hex"    -- N líneas en hexadecimal
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        x       : in signed (WX - 1 downto 0);
        x_val   : in STD_LOGIC;
        y       : out signed (WO - 1 downto 0);
        y_val   : out STD_LOGIC
    );
end fir_ts;

architecture Behavioral of fir_ts is

    constant M : natural := if SIMETRICO then (N + 1) / 2 else N;   -- productos distintos
    constant WP : natural := WX + WC;                       -- bits de un producto

    type coeficientes_t is array (0 to N - 1) of signed (WC - 1 downto 0);
    signal c : coeficientes_t;

    signal xr : signed (WX - 1 downto 0);          -- etapa 1: entrada, llega a todos
    signal p : signed (M * WP - 1 downto 0);        -- etapa 2: productos (DSP)
    signal s : signed (N * WA - 1 downto 0);        -- etapa 3: sumas parciales
    signal v1, v2, v3 : STD_LOGIC;                  -- validez de cada etapa

begin

    process(clk)
    begin
        if rst = '1' then
            c <= (others => (others => '0'));
        elsif rising_edge(clk) then
            c <= read_coeficients(COEF);
        end if;
    end process;

    -- Etapa 1: entrada, llega a todos
    xr <= x;

    -- Etapa 2: productos (DSP)
    generate
        for k in M - 1 downto 0 loop
            p(k * WP + WP - 1 downto k * WP) <= xr * c(k);
        end loop;
    end generate;

    -- Etapa 3: sumas parciales
    process(clk)
    begin
        if rst = '1' then
            s <= (others => (others => '0'));
        elsif rising_edge(clk) and v2 = '1' then
            for k in N - 1 downto 0 loop
                if k < M then
                    s(k * WA + WA - 1 downto k * WA) <= s((k + 1) * WA + WA - 1 downto (k + 1) * WA) + p(k);
                else
                    s(k * WA + WA - 1 downto k * WA) <= s((k + 1) * WA + WA - 1 downto (k + 1) * WA);
                end if;
            end loop;
        end if;
    end process;

    -- Etapa 4: redondeo al más cercano y saturación a WO bits
    signal s0, rnd, r : signed (WA + 1 downto 0);

begin

    process(clk)
    begin
        if rst = '1' then
            v1 <= '0';
            v2 <= '0';
            v3 <= '0';
            y_val <= '0';
            y <= (others => '0');
        elsif rising_edge(clk) then
            -- Etapa 4: redondeo al más cercano y saturación a WO bits
            s0 <= signed(s(WA - 1 downto 0));
            rnd <= (1 <<< (FRAC - 1));
            r <= (s0 + rnd) >>> FRAC;
            v3 <= '1';
            if r > signed((1 <<< (WO - 1)) - 1) then
                y <= (signed((1 <<< (WO - 1))) - 1);
            elsif r < -(signed(1 <<< (WO - 1))) then
                y <= -(signed(1 <<< (WO - 1)));
            else
                y <= r(WO - 1 downto 0);
            end if;
        end if;
    end process;

end Behavioral;

function read_coeficients return coeficientes_t is
    file f : text open READ_MODE is COEF;
    variable line_number : natural := 0;
    variable c_temp : signed (WC - 1 downto 0);
begin
    while not endfile(f) loop
        readline(f, line_number);
        read(f, c_temp);
        if line_number = N then
            exit;
        end if;
        return coeficientes_t'(c_temp & c);
    end loop;
    return (others => (others => '0'));
end function;

function read_coeficients(COEF : string) return coeficientes_t is
begin
    return read_coeficients;
end function;
